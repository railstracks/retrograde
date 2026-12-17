unit BackSVGA;

{$MODE OBJFPC}

interface

uses
  Render,
  RendCfg,
  Surf2D,
  EngLog,
  EngState,
  Palette;

{$IFDEF GO32V2}
type
  TVBEModeInfo = packed record
    ModeAttributes   : Word;
    WinAAttributes   : Byte;
    WinBAttributes   : Byte;
    WinGranularity   : Word;
    WinSize          : Word;
    WinASegment      : Word;
    WinBSegment      : Word;
    WinFuncPtr       : Pointer;
    BytesPerScanLine : Word;
    XResolution      : Word;
    YResolution      : Word;
    XCharSize        : Byte;
    YCharSize        : Byte;
    NumberOfPlanes   : Byte;
    BitsPerPixel     : Byte;
    NumberOfBanks    : Byte;
    MemoryModel      : Byte;
    BankSize         : Byte;
    NumberOfImagePages : Byte;
    Reserved1        : Byte;
    RedMaskSize      : Byte;
    RedFieldPosition : Byte;
    GreenMaskSize    : Byte;
    GreenFieldPosition : Byte;
    BlueMaskSize     : Byte;
    BlueFieldPosition : Byte;
    RsvdMaskSize     : Byte;
    RsvdFieldPosition : Byte;
    DirectColorModeInfo : Byte;
    PhysBasePtr      : LongWord;
    OffScreenMemOffset : LongWord;
    OffScreenMemSize : Word;
    Reserved2        : array[0..205] of Byte;
  end;

  TVBEInfo = packed record
    Signature   : array[0..3] of Char;
    Version     : Word;
    OEMStringPtr : Pointer;
    Capabilities : array[0..3] of Byte;
    VideoModePtr : Pointer;
    TotalMemory : Word;
    { Pad to 512 bytes per VBE 2.0 spec }
    Reserved    : array[0..491] of Byte;
  end;
{$ENDIF}

type
  TSVGABackend = class(TInterfacedObject, IRenderBackend)
  private
    FSurface : TSurf2D;
{$IFDEF GO32V2}
    FModeInfo : TVBEModeInfo;
    FBankGranBytes : LongInt;
    FBankSizeBytes : LongInt;
    FWinSeg : Word;
    FBytesPerLine : Word;
    FScale : Integer;
    FOffsetY : Integer;
    FActive : Boolean;
    FRowBuf : array of Byte;
{$ENDIF}
  public
    constructor Create(ASurface: TSurf2D);

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

function SVGAAvailable: Boolean;

implementation

{$IFDEF GO32V2}
uses
  Dos,
  Go32,
  SysUtils;
{$ENDIF}

const
  SVGA_MODE_640x480x8 = $0101;
  SVGA_MODE_640x400x8 = $0100;
  SVGA_TARGET_WIDTH  = 640;

{$IFDEF GO32V2}
function VbeGetModeInfo(Mode: Word; var Info: TVBEModeInfo): Boolean; forward;
function VbeProbe(var Info: TVBEInfo): Boolean; forward;
procedure VbeSetBank(Bank: Word); forward;

var
  SVGASelectedMode : Word = 0;
  VbeDosMem  : LongInt = 0;
  VbeDosSeg  : Word;
  VbeDosSel  : Word;
  VbeDosUseSelector : Boolean = False;

procedure DosBufPut(var Data; Size: Word);
begin
  if VbeDosUseSelector then
    dosmemput(VbeDosSel, 0, Data, Size)
  else
    dosmemput(VbeDosSeg, 0, Data, Size);
end;

procedure DosBufGet(var Data; Size: Word);
begin
  if VbeDosUseSelector then
    dosmemget(VbeDosSel, 0, Data, Size)
  else
    dosmemget(VbeDosSeg, 0, Data, Size);
end;

procedure EnsureVbeDosBuffer;
var
  bufSize : LongInt;
begin
  if VbeDosMem <> 0 then Exit;

  bufSize := SizeOf(TVBEInfo);
  if SizeOf(TVBEModeInfo) > bufSize then
    bufSize := SizeOf(TVBEModeInfo);

  VbeDosMem := global_dos_alloc(bufSize);
  if VbeDosMem = 0 then
    Halt(1); { or log + fail }

  VbeDosSeg := VbeDosMem shr 16;
  VbeDosSel := VbeDosMem and $FFFF;
  VbeDosUseSelector := False;
  LogMsg(
    'VBE DOS buffer: ' +
    'TVBEInfo=' + IntToStr(SizeOf(TVBEInfo)) +
    ' TVBEModeInfo=' + IntToStr(SizeOf(TVBEModeInfo)) +
    ' Alloc=' + IntToStr(bufSize) +
    ' Seg=' + IntToStr(VbeDosSeg) +
    ' Sel=' + IntToStr(VbeDosSel)
  );
end;

procedure WriteVRAM(
  WinSeg: Word;
  BankGranBytes: LongInt;
  BankSizeBytes: LongInt;
  Offset: LongInt;
  Src: PByte;
  Count: LongInt
);
var
  bank    : LongInt;
  bankOff : LongInt;
  chunk   : LongInt;
  lastBank: LongInt;
begin
  lastBank := -1;
  while Count > 0 do
  begin
    bank    := Offset div BankSizeBytes;
    bankOff := Offset mod BankSizeBytes;

    if bank <> lastBank then
    begin
      { VBE 4F05h takes the window position in units of WinGranularity,
        not of WinSize: on a card with a 4 KB granularity and a 64 KB
        window, window-sized bank N starts at position N * 16. }
      VbeSetBank(Word(bank * (BankSizeBytes div BankGranBytes)));
      lastBank := bank;
    end;

    chunk := BankSizeBytes - bankOff;
    if chunk > Count then
      chunk := Count;

    dosmemput(WinSeg, bankOff, Src^, chunk);

    Inc(Offset, chunk);
    Inc(Src, chunk);
    Dec(Count, chunk);
  end;
end;

procedure SetPaletteVGA;
var
  pal : TVgaPalette6;
  i   : Integer;
begin
  BuildVgaPalette6(pal);
  Port[$3C8] := 0;  { start at color 0 }
  for i := 0 to 255 do
  begin
    Port[$3C9] := pal[i][0];
    Port[$3C9] := pal[i][1];
    Port[$3C9] := pal[i][2];
  end;
end;
{$ENDIF}

function SVGAAvailable: Boolean;
{$IFDEF GO32V2}
var
  VBE : TVBEInfo;
  Info : TVBEModeInfo;
  ok0100 : Boolean;
  ok0101 : Boolean;
  okBanked : Boolean;
  okMode   : Boolean;
  major : Integer;
  minor : Integer;
begin
  LogMsg('SVGAAvailable: entered');
  if VbeProbe(VBE) then
  begin
    LogMsg('SVGAAvailable: VBE probe OK, version ' + IntToStr(VBE.Version shr 8) + '.' + IntToStr(VBE.Version and $FF));
    StateSetString('VBE_OK', '1');
    major := VBE.Version shr 8;
    minor := VBE.Version and $FF;
    StateSetString('VBE_VERSION', IntToStr(major) + '.' + IntToStr(minor));
  end
  else
  begin
    LogMsg('SVGAAvailable: VBE probe FAILED');
    StateSetString('VBE_OK', '0');
    StateSetString('VBE_VERSION', '');
    StateSetString('VBE_MODE_0100', '0');
    StateSetString('VBE_MODE_0101', '0');
    Exit(False);
  end;

  ok0100 := VbeGetModeInfo($0100, Info);
  if ok0100 then
    StateSetString('VBE_MODE_0100', '1')
  else
    StateSetString('VBE_MODE_0100', '0');

  ok0101 := VbeGetModeInfo($0101, Info);
  if ok0101 then
    StateSetString('VBE_MODE_0101', '1')
  else
    StateSetString('VBE_MODE_0101', '0');

  SVGASelectedMode := 0;

  if VbeGetModeInfo(SVGA_MODE_640x480x8, Info) then
  begin
    okBanked :=
      (Info.WinASegment <> 0) and
      ((Info.WinAAttributes and $01) <> 0) and
      (Info.WinGranularity > 0) and
      (Info.WinSize > 0) and
      ((Info.MemoryModel = 3) or (Info.MemoryModel = 4)) and
      (Info.NumberOfPlanes = 1);

    okMode :=
      (Info.BitsPerPixel = 8) and
      ((Info.ModeAttributes and $0001) <> 0) and
      ((Info.ModeAttributes and $0010) <> 0);

    LogMsg(
      'SVGAAvailable: 640x480 test: ' +
      'BPP=' + IntToStr(Info.BitsPerPixel) +
      ' MM=' + IntToStr(Info.MemoryModel) +
      ' WinA=' + IntToStr(Info.WinAAttributes) +
      ' Gran=' + IntToStr(Info.WinGranularity) +
      ' Size=' + IntToStr(Info.WinSize)
    );

    if okBanked and okMode then
    begin
      LogMsg('SVGAAvailable: selecting mode 640x480x8');
      SVGASelectedMode := SVGA_MODE_640x480x8;
    end;
  end;

  if SVGASelectedMode = 0 then
  begin
    if VbeGetModeInfo(SVGA_MODE_640x400x8, Info) then
    begin
      LogMsg('SVGAAvailable: 640x480 rejected, trying 640x400');

      okBanked :=
        (Info.WinASegment <> 0) and
        ((Info.WinAAttributes and $01) <> 0) and
        (Info.WinGranularity > 0) and
        (Info.WinSize > 0) and
        ((Info.MemoryModel = 3) or (Info.MemoryModel = 4)) and
        (Info.NumberOfPlanes = 1);

      okMode :=
        (Info.BitsPerPixel = 8) and
        ((Info.ModeAttributes and $0001) <> 0) and
        ((Info.ModeAttributes and $0010) <> 0);

      if okBanked and okMode then
        SVGASelectedMode := SVGA_MODE_640x400x8;
    end;
  end;

  if SVGASelectedMode <> 0 then
    LogMsg('SVGAAvailable: SUCCESS')
  else
    LogMsg('SVGAAvailable: FAILED');

  Result := SVGASelectedMode <> 0;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

constructor TSVGABackend.Create(ASurface: TSurf2D);
begin
  inherited Create;
  FSurface := ASurface;
{$IFDEF GO32V2}
  FActive := False;
  FScale := 1;
  FOffsetY := 0;
{$ENDIF}
end;

{$IFDEF GO32V2}
function VbeProbe(var Info: TVBEInfo): Boolean;
var
  Regs : Registers;
  axVal  : Word;
  infoSeg : TVBEInfo;
  infoSel : TVBEInfo;
  sigSeg : string;
  sigSel : string;
begin
  EnsureVbeDosBuffer;

  FillChar(Regs, SizeOf(Regs), 0);   { 🔴 REQUIRED }
  Regs.AX := $4F00;
  Regs.ES := VbeDosSeg;
  Regs.DI := 0;
  Intr($10, Regs);

  axVal := Regs.AX;
  if Regs.AX <> $004F then
  begin
    LogMsg('SVGAAvailable: VBE probe failed, AX=' + IntToHex(axVal, 4));
    Exit(False);
  end;

  dosmemget(VbeDosSeg, 0, infoSeg, SizeOf(infoSeg));
  sigSeg :=
    IntToHex(Ord(infoSeg.Signature[0]), 2) +
    IntToHex(Ord(infoSeg.Signature[1]), 2) +
    IntToHex(Ord(infoSeg.Signature[2]), 2) +
    IntToHex(Ord(infoSeg.Signature[3]), 2);

  if sigSeg = '56455341' then
  begin
    VbeDosUseSelector := False;
    Info := infoSeg;
    LogMsg('SVGAAvailable: VBE signature hex seg=' + sigSeg);
  end
  else
  begin
    dosmemget(VbeDosSel, 0, infoSel, SizeOf(infoSel));
    sigSel :=
      IntToHex(Ord(infoSel.Signature[0]), 2) +
      IntToHex(Ord(infoSel.Signature[1]), 2) +
      IntToHex(Ord(infoSel.Signature[2]), 2) +
      IntToHex(Ord(infoSel.Signature[3]), 2);
    LogMsg('SVGAAvailable: VBE signature hex seg=' + sigSeg + ' sel=' + sigSel);
    if sigSel <> '56455341' then
      Exit(False);
    VbeDosUseSelector := True;
    Info := infoSel;
  end;
  Result := (Info.Signature = 'VESA');
end;
{$ENDIF}

{$IFDEF GO32V2}
function VbeGetModeInfo(Mode: Word; var Info: TVBEModeInfo): Boolean;
var
  Regs : Registers;
begin
  EnsureVbeDosBuffer;

  FillChar(Regs, SizeOf(Regs), 0);   { 🔴 REQUIRED }
  Regs.AX := $4F01;
  Regs.CX := Mode;
  Regs.ES := VbeDosSeg;
  Regs.DI := 0;
  Intr($10, Regs);

  if Regs.AX <> $004F then
    Exit(False);

  DosBufGet(Info, SizeOf(Info));
  Result := True;
end;

function VbeSetMode(Mode: Word): Boolean;
var
  Regs : Registers;
begin
  FillChar(Regs, SizeOf(Regs), 0);

  Regs.AX := $4F02;                { VBE Set Mode }
  Regs.BX := Mode and $3FFF;       { clear LFB bit }

  Intr($10, Regs);

  Result := Regs.AX = $004F;
end;

procedure VbeSetBank(Bank: Word);
var
  Regs : Registers;
begin
  FillChar(Regs, SizeOf(Regs), 0);   { 🔴 REQUIRED }
  Regs.AX := $4F05;
  Regs.BX := 0;
  Regs.DX := Bank;
  Intr($10, Regs);
end;
{$ENDIF}

procedure TSVGABackend.Init(const Desc: TSurfaceDesc);
{$IFDEF GO32V2}
var
  testPattern : array[0..15] of Byte;
  testRead    : array[0..15] of Byte;
  testOk      : Boolean;
  i           : Integer;
begin
  LogMsg('SVGA.Init: entered');
  { Reset state early and unconditionally }
  FActive := False;
  FScale := 1;
  FOffsetY := 0;
  StateSetString('SVGA_ACTIVE', '0');

  { No SVGA mode selected during detection }
  if SVGASelectedMode = 0 then
  begin
    LogMsg('SVGA.Init: exit – no selected mode');
    Exit;
  end;

  { Fetch mode info FIRST — this populates FModeInfo }
  if not VbeGetModeInfo(SVGASelectedMode, FModeInfo) then
  begin
    LogMsg('SVGA.Init: exit – VbeGetModeInfo failed');
    Exit;
  end;
  LogMsg(
    'SVGA.Init: mode info: ' +
    'X=' + IntToStr(FModeInfo.XResolution) +
    ' Y=' + IntToStr(FModeInfo.YResolution) +
    ' BPP=' + IntToStr(FModeInfo.BitsPerPixel) +
    ' MM=' + IntToStr(FModeInfo.MemoryModel) +
    ' Planes=' + IntToStr(FModeInfo.NumberOfPlanes) +
    ' WinA=' + IntToStr(FModeInfo.WinAAttributes) +
    ' WinSeg=' + IntToStr(FModeInfo.WinASegment) +
    ' Gran=' + IntToStr(FModeInfo.WinGranularity) +
    ' Size=' + IntToStr(FModeInfo.WinSize) +
    ' BPSL=' + IntToStr(FModeInfo.BytesPerScanLine)
  );

  { Validate mode capabilities }
  if (FModeInfo.BitsPerPixel <> 8) or
     ((FModeInfo.ModeAttributes and $0001) = 0) or
     ((FModeInfo.ModeAttributes and $0010) = 0) or
     (FModeInfo.WinASegment = 0) or
     ((FModeInfo.WinAAttributes and $01) = 0) or
     ((FModeInfo.WinAAttributes and $02) = 0) or
     (FModeInfo.WinGranularity = 0) or
     (FModeInfo.WinSize = 0) or
     (FModeInfo.MemoryModel <> 4) or
     (FModeInfo.NumberOfPlanes <> 1) then
  begin
    LogMsg(
      'SVGA.Init: exit – validation failed: ' +
      'BPP=' + IntToStr(FModeInfo.BitsPerPixel) +
      ' MM=' + IntToStr(FModeInfo.MemoryModel) +
      ' WinA=' + IntToStr(FModeInfo.WinAAttributes)
    );
    Exit;
  end;

  { Now that FModeInfo is valid, we can size the row buffer safely }
  SetLength(FRowBuf, FModeInfo.XResolution);
  LogMsg('SVGA.Init: row buffer length=' + IntToStr(Length(FRowBuf)));

  { Activate the SVGA mode }
  if not VbeSetMode(SVGASelectedMode) then
  begin
    LogMsg('SVGA.Init: exit – VbeSetMode failed');
    Exit;
  end;

  LogMsg('SVGA.Init: VBE mode set');

  { Cache banking and layout information }
  FBankGranBytes := FModeInfo.WinGranularity * 1024;
  FBankSizeBytes := FModeInfo.WinSize * 1024;
  FWinSeg := FModeInfo.WinASegment;
  FBytesPerLine := FModeInfo.BytesPerScanLine;
  LogMsg(
    'SVGA.Init: banked window: ' +
    'GranBytes=' + IntToStr(FBankGranBytes) +
    ' SizeBytes=' + IntToStr(FBankSizeBytes) +
    ' WinSeg=' + IntToStr(FWinSeg) +
    ' BPL=' + IntToStr(FBytesPerLine)
  );

  { Diagnostic: verify VRAM segment is writable via dosmemput/get }
  FillChar(testPattern, SizeOf(testPattern), 0);
  for i := 0 to High(testPattern) do
    testPattern[i] := Byte(i);
  FillChar(testRead, SizeOf(testRead), 0);
  VbeSetBank(0);
  dosmemput(FWinSeg, 0, testPattern, SizeOf(testPattern));
  dosmemget(FWinSeg, 0, testRead, SizeOf(testRead));
  testOk := True;
  for i := 0 to High(testPattern) do
    if testRead[i] <> testPattern[i] then
    begin
      testOk := False;
      Break;
    end;
  if testOk then
    LogMsg('SVGA.Init: vram test readback OK')
  else
    LogMsg(
      'SVGA.Init: vram test readback mismatch, first=' +
      IntToStr(testRead[0]) + ' last=' + IntToStr(testRead[High(testRead)])
    );

  { Determine scaling strategy }
  if (FModeInfo.XResolution = Desc.Width) and
     (FModeInfo.YResolution = Desc.Height) then
  begin
    FScale := 1;
  end
  else if (FModeInfo.XResolution = Desc.Width * 2) and
          (FModeInfo.YResolution >= Desc.Height * 2) then
  begin
    FScale := 2;
    FOffsetY := (FModeInfo.YResolution - (Desc.Height * 2)) div 2;
  end
  else
    Exit;
  LogMsg('SVGA.Init: scale=' + IntToStr(FScale) + ' offsetY=' + IntToStr(FOffsetY));

  { Final sanity check }
  if (FBankGranBytes = 0) or (FBankSizeBytes = 0) then
    Exit;

  LogMsg('SVGA.Init: VBE mode set');
  SetPaletteVGA;
  LogMsg('SVGA.Init: palette initialized (VGA 256)');

  { Success }
  FActive := True;
  StateSetString('SVGA_ACTIVE', '1');
  StateSetString(
    'VIDEOMODE',
    IntToStr(FModeInfo.XResolution) + 'x' +
    IntToStr(FModeInfo.YResolution) + 'x' +
    IntToStr(FModeInfo.BitsPerPixel)
  );
  StateSetString('VIDEOMODE_W', IntToStr(FModeInfo.XResolution));
  StateSetString('VIDEOMODE_H', IntToStr(FModeInfo.YResolution));
  StateSetString('VIDEOMODE_BPP', IntToStr(FModeInfo.BitsPerPixel));
  LogMsg('SVGA.Init: SUCCESS, SVGA_ACTIVE=1');
end;
{$ELSE}
begin
  { Linux stub: no SVGA backend }
end;
{$ENDIF}

procedure TSVGABackend.Present;
{$IFDEF GO32V2}
var
  x, y   : Integer;
  srcRow : PByte;
  destOff : LongInt;
begin
  if FBytesPerLine < FModeInfo.XResolution then
    Exit;
  if not FActive then
    Exit;

  if GetBasic2DVSyncEnabled then
  begin
    while (Port[$3DA] and $08) <> 0 do ;
    while (Port[$3DA] and $08) = 0 do ;
  end;

  if FScale = 1 then
  begin
    for y := 0 to FSurface.Height - 1 do
    begin
      srcRow := PByte(PtrUInt(FSurface.Pixels) + PtrUInt(y * FSurface.Width));
      destOff := LongInt(y) * FBytesPerLine;

      WriteVRAM(
        FWinSeg,
        FBankGranBytes,
        FBankSizeBytes,
        destOff,
        srcRow,
        FSurface.Width
      );
    end;
    Exit;
  end;

  if FScale = 2 then
  begin
    if (FSurface.Width * 2) > Length(FRowBuf) then
      Exit;
    for y := 0 to FSurface.Height - 1 do
    begin
      srcRow := PByte(PtrUInt(FSurface.Pixels) + PtrUInt(y * FSurface.Width));

      for x := 0 to FSurface.Width - 1 do
      begin
        FRowBuf[x * 2] := srcRow[x];
        FRowBuf[x * 2 + 1] := srcRow[x];
      end;

      destOff := LongInt(y * 2 + FOffsetY) * FBytesPerLine;
      WriteVRAM(
        FWinSeg,
        FBankGranBytes,
        FBankSizeBytes,
        destOff,
        @FRowBuf[0],
        FModeInfo.XResolution
      );

      destOff := LongInt(y * 2 + 1 + FOffsetY) * FBytesPerLine;
      WriteVRAM(
        FWinSeg,
        FBankGranBytes,
        FBankSizeBytes,
        destOff,
        @FRowBuf[0],
        FModeInfo.XResolution
      );
    end;
  end;
end;
{$ELSE}
begin
  { Linux stub: no SVGA backend }
end;
{$ENDIF}

procedure TSVGABackend.Shutdown;
{$IFDEF GO32V2}
var
  Regs : Registers;
begin
  LogMsg('SVGA.Shutdown: entered');
  if not FActive then
    Exit;

  { Restore text mode via VBE }
  Regs.AX := $4F02;
  Regs.BX := $0003;
  Intr($10, Regs);

  FActive := False;
  StateSetString('SVGA_ACTIVE', '0');
end;
{$ELSE}
begin
  { Linux stub: no SVGA backend }
end;
{$ENDIF}

end.
