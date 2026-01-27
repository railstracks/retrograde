unit BackCGA;

{$MODE OBJFPC}

interface

uses
  Render,
  RendCfg,
  Surf2D,
  EngLog,
  EngState,
  Palette;

type
  TCgaMap = array[0..255] of Byte;

type
  TCGABackend = class(TInterfacedObject, IRenderBackend)
  private
    FSurface : TSurf2D;
{$IFDEF GO32V2}
    FMap : TCgaMap;
    FRowBuf : array of Byte;
{$ENDIF}
  public
    constructor Create(ASurface: TSurf2D);

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

implementation

{$IFDEF GO32V2}
uses
  Dos,
  Go32;
{$ENDIF}

const
  CGA_SEGMENT       = $B800;
  CGA_WIDTH         = 320;
  CGA_HEIGHT        = 200;
  CGA_BYTES_PER_ROW = 80;   { 320 / 4 pixels per byte }
  CGA_ODD_OFFSET    = $2000;

{ ---------------- Lifecycle ---------------- }

constructor TCGABackend.Create(ASurface: TSurf2D);
begin
  inherited Create;
  FSurface := ASurface;
end;

{$IFDEF GO32V2}
procedure SetVideoMode(Mode: Byte);
var
  Regs : Registers;
begin
  Regs.AH := $00;
  Regs.AL := Mode;
  Intr($10, Regs);
end;

procedure SetPaletteCGA;
begin
  { Palette 1, high intensity: cyan/magenta/white on black }
  Port[$3D9] := $30;
end;

procedure BuildCgaMap(out Map: TCgaMap);
var
  pal : TVgaPalette6;
  i   : Integer;
  r   : Integer;
  g   : Integer;
  b   : Integer;
  luma: Integer;
begin
  BuildVgaPalette6(pal);
  for i := 0 to 255 do
  begin
    r := pal[i][0];
    g := pal[i][1];
    b := pal[i][2];
    luma := (r * 30 + g * 59 + b * 11) div 100;
    if luma < 8 then
      Map[i] := 0
    else if luma > 42 then
      Map[i] := 3
    else if g >= r then
      Map[i] := 1
    else
      Map[i] := 2;
  end;
end;
{$ENDIF}

procedure TCGABackend.Init(const Desc: TSurfaceDesc);
begin
{$IFDEF GO32V2}
  LogMsg('CGA.Init: switching to Mode 04h');
  SetVideoMode($04);
  LogMsg('CGA.Init: mode set');
  if (Desc.Width <> CGA_WIDTH) or (Desc.Height <> CGA_HEIGHT) then
    LogMsg('CGA.Init: surface size differs from 320x200 (cropping)');
  SetPaletteCGA;
  BuildCgaMap(FMap);
  SetLength(FRowBuf, CGA_BYTES_PER_ROW);
  StateSetString('SVGA_ACTIVE', '0');
  StateSetString('VIDEOMODE', '320x200x2');
  StateSetString('VIDEOMODE_W', '320');
  StateSetString('VIDEOMODE_H', '200');
  StateSetString('VIDEOMODE_BPP', '2');
{$ELSE}
  { Linux stub: no CGA backend }
{$ENDIF}
end;

procedure TCGABackend.Shutdown;
begin
{$IFDEF GO32V2}
  LogMsg('CGA.Shutdown: restoring text mode');
  SetVideoMode($03);
{$ELSE}
  { Linux stub: no CGA backend }
{$ENDIF}
end;

{ ---------------- Presentation ---------------- }

procedure TCGABackend.Present;
{$IFDEF GO32V2}
var
  y        : Integer;
  x        : Integer;
  byteIdx  : Integer;
  maxW     : Integer;
  maxH     : Integer;
  baseOff  : LongInt;
  srcRow   : PByte;
  p0, p1, p2, p3 : Byte;
begin
  if GetBasic2DVSyncEnabled then
  begin
    while (Port[$3DA] and $08) <> 0 do ;
    while (Port[$3DA] and $08) = 0 do ;
  end;

  if Length(FRowBuf) <> CGA_BYTES_PER_ROW then
    SetLength(FRowBuf, CGA_BYTES_PER_ROW);

  maxW := FSurface.Width;
  if maxW > CGA_WIDTH then
    maxW := CGA_WIDTH;
  maxH := FSurface.Height;
  if maxH > CGA_HEIGHT then
    maxH := CGA_HEIGHT;

  for y := 0 to maxH - 1 do
  begin
    FillChar(FRowBuf[0], CGA_BYTES_PER_ROW, 0);
    srcRow := PByte(PtrUInt(FSurface.Pixels) + PtrUInt(y * FSurface.Width));

    x := 0;
    byteIdx := 0;
    while x < maxW do
    begin
      p0 := FMap[srcRow[x]];
      if x + 1 < maxW then p1 := FMap[srcRow[x + 1]] else p1 := 0;
      if x + 2 < maxW then p2 := FMap[srcRow[x + 2]] else p2 := 0;
      if x + 3 < maxW then p3 := FMap[srcRow[x + 3]] else p3 := 0;
      FRowBuf[byteIdx] := (p0 shl 6) or (p1 shl 4) or (p2 shl 2) or p3;
      Inc(byteIdx);
      Inc(x, 4);
    end;

    baseOff := (y and 1) * CGA_ODD_OFFSET + (y shr 1) * CGA_BYTES_PER_ROW;
    dosmemput(CGA_SEGMENT, baseOff, FRowBuf[0], CGA_BYTES_PER_ROW);
  end;
end;
{$ELSE}
begin
  { Linux stub: no CGA backend }
end;
{$ENDIF}

end.
