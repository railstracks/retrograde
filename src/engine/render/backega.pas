unit BackEGA;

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
  TEgaMap = array[0..255] of Byte;

type
  TEGABackend = class(TInterfacedObject, IRenderBackend)
  private
    FSurface : TSurf2D;
{$IFDEF GO32V2}
    FMap : TEgaMap;
    FPlaneBuf : array[0..3] of array of Byte;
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
  EGA_SEGMENT       = $A000;
  EGA_WIDTH         = 320;
  EGA_HEIGHT        = 200;
  EGA_BYTES_PER_ROW = 40; { 320 / 8 pixels per byte per plane }

{$IFDEF GO32V2}
procedure SetVideoMode(Mode: Byte);
var
  Regs : Registers;
begin
  Regs.AH := $00;
  Regs.AL := Mode;
  Intr($10, Regs);
end;

procedure SetEgaPalette;
var
  i : Byte;
begin
  { Map palette indexes 0..15 directly, reset AC flip-flop via 3DA }
  Port[$3DA];
  Port[$3C0] := $00;
  for i := 0 to 15 do
  begin
    Port[$3DA];
    Port[$3C0] := i;
    Port[$3C0] := i;
  end;
  Port[$3DA];
  Port[$3C0] := $20;
end;

procedure SetMapMask(Mask: Byte);
begin
  Port[$3C4] := 2;
  Port[$3C5] := Mask;
end;

procedure SetGraphicsDefaults;
begin
  { Write mode 0 }
  Port[$3CE] := 5;
  Port[$3CF] := 0;
  { Bit mask = 0xFF }
  Port[$3CE] := 8;
  Port[$3CF] := $FF;
end;

procedure BuildEgaMap(out Map: TEgaMap);
const
  BASE: array[0..15, 0..2] of Byte = (
    (0, 0, 0), (0, 0, 42), (0, 42, 0), (0, 42, 42),
    (42, 0, 0), (42, 0, 42), (42, 21, 0), (42, 42, 42),
    (21, 21, 21), (21, 21, 63), (21, 63, 21), (21, 63, 63),
    (63, 21, 21), (63, 21, 63), (63, 63, 21), (63, 63, 63)
  );
var
  pal : TVgaPalette6;
  i, j : Integer;
  dr, dg, db : Integer;
  dist, best : Integer;
  bestIdx : Integer;
begin
  BuildVgaPalette6(pal);
  for i := 0 to 255 do
  begin
    best := High(Integer);
    bestIdx := 0;
    for j := 0 to 15 do
    begin
      dr := Integer(pal[i][0]) - Integer(BASE[j][0]);
      dg := Integer(pal[i][1]) - Integer(BASE[j][1]);
      db := Integer(pal[i][2]) - Integer(BASE[j][2]);
      dist := dr * dr + dg * dg + db * db;
      if dist < best then
      begin
        best := dist;
        bestIdx := j;
      end;
    end;
    Map[i] := Byte(bestIdx);
  end;
end;
{$ENDIF}

{ ---------------- Lifecycle ---------------- }

constructor TEGABackend.Create(ASurface: TSurf2D);
begin
  inherited Create;
  FSurface := ASurface;
end;

procedure TEGABackend.Init(const Desc: TSurfaceDesc);
begin
{$IFDEF GO32V2}
  LogMsg('EGA.Init: switching to Mode 0Dh');
  SetVideoMode($0D);
  LogMsg('EGA.Init: mode set');
  if (Desc.Width <> EGA_WIDTH) or (Desc.Height <> EGA_HEIGHT) then
    LogMsg('EGA.Init: surface size differs from 320x200 (cropping)');
  SetGraphicsDefaults;
  SetEgaPalette;
  BuildEgaMap(FMap);
  SetLength(FPlaneBuf[0], EGA_BYTES_PER_ROW);
  SetLength(FPlaneBuf[1], EGA_BYTES_PER_ROW);
  SetLength(FPlaneBuf[2], EGA_BYTES_PER_ROW);
  SetLength(FPlaneBuf[3], EGA_BYTES_PER_ROW);
  StateSetString('SVGA_ACTIVE', '0');
  StateSetString('VIDEOMODE', '320x200x4');
  StateSetString('VIDEOMODE_W', '320');
  StateSetString('VIDEOMODE_H', '200');
  StateSetString('VIDEOMODE_BPP', '4');
{$ELSE}
  { Linux stub: no EGA backend }
{$ENDIF}
end;

procedure TEGABackend.Shutdown;
begin
{$IFDEF GO32V2}
  LogMsg('EGA.Shutdown: restoring text mode');
  SetVideoMode($03);
{$ELSE}
  { Linux stub: no EGA backend }
{$ENDIF}
end;

{ ---------------- Presentation ---------------- }

procedure TEGABackend.Present;
{$IFDEF GO32V2}
var
  y        : Integer;
  x        : Integer;
  byteIdx  : Integer;
  maxW     : Integer;
  maxH     : Integer;
  baseOff  : LongInt;
  srcRow   : PByte;
  idx      : Byte;
  bit      : Byte;
  mask     : Byte;
  plane    : Integer;
begin
  if GetBasic2DVSyncEnabled then
  begin
    while (Port[$3DA] and $08) <> 0 do ;
    while (Port[$3DA] and $08) = 0 do ;
  end;

  maxW := FSurface.Width;
  if maxW > EGA_WIDTH then
    maxW := EGA_WIDTH;
  maxH := FSurface.Height;
  if maxH > EGA_HEIGHT then
    maxH := EGA_HEIGHT;

  for y := 0 to maxH - 1 do
  begin
    FillChar(FPlaneBuf[0][0], EGA_BYTES_PER_ROW, 0);
    FillChar(FPlaneBuf[1][0], EGA_BYTES_PER_ROW, 0);
    FillChar(FPlaneBuf[2][0], EGA_BYTES_PER_ROW, 0);
    FillChar(FPlaneBuf[3][0], EGA_BYTES_PER_ROW, 0);

    srcRow := PByte(PtrUInt(FSurface.Pixels) + PtrUInt(y * FSurface.Width));
    for x := 0 to maxW - 1 do
    begin
      idx := FMap[srcRow[x]];
      bit := 7 - Byte(x and 7);
      mask := Byte(1 shl bit);
      byteIdx := x shr 3;
      if (idx and 1) <> 0 then
        FPlaneBuf[0][byteIdx] := FPlaneBuf[0][byteIdx] or mask;
      if (idx and 2) <> 0 then
        FPlaneBuf[1][byteIdx] := FPlaneBuf[1][byteIdx] or mask;
      if (idx and 4) <> 0 then
        FPlaneBuf[2][byteIdx] := FPlaneBuf[2][byteIdx] or mask;
      if (idx and 8) <> 0 then
        FPlaneBuf[3][byteIdx] := FPlaneBuf[3][byteIdx] or mask;
    end;

    baseOff := LongInt(y) * EGA_BYTES_PER_ROW;
    for plane := 0 to 3 do
    begin
      SetMapMask(Byte(1 shl plane));
      dosmemput(EGA_SEGMENT, baseOff, FPlaneBuf[plane][0], EGA_BYTES_PER_ROW);
    end;
  end;
end;
{$ELSE}
begin
  { Linux stub: no EGA backend }
end;
{$ENDIF}

end.
