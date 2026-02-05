unit Palette;

{$MODE OBJFPC}

interface

uses
  S3DCore;

const
  SHADE_LEVELS = 16;

type
  TVgaPalette6  = array[0..255, 0..2] of Byte;
  TVgaPalette32 = array[0..255] of Cardinal;

procedure BuildVgaPalette6(out Pal: TVgaPalette6);
procedure BuildVgaPalette32(out Pal: TVgaPalette32);
function ShadeColor(Base: Byte; Intensity: TFixed): Byte;
function ShadeRowPtr(Base: Byte): PByte;

implementation

const
  VGA_BASE_COLORS: array[0..15, 0..2] of Byte = (
    (0, 0, 0), (0, 0, 42), (0, 42, 0), (0, 42, 42),
    (42, 0, 0), (42, 0, 42), (42, 21, 0), (42, 42, 42),
    (21, 21, 21), (21, 21, 63), (21, 63, 21), (21, 63, 63),
    (63, 21, 21), (63, 21, 63), (63, 63, 21), (63, 63, 63)
  );
  VGA_CUBE_STEPS: array[0..5] of Byte = (0, 12, 24, 36, 48, 63);
type
  TShadeRamp = array[0..255, 0..SHADE_LEVELS - 1] of Byte;

var
  ShadeRamp: TShadeRamp;
  ShadeReady: Boolean = False;

procedure EnsureShadeRamp;
var
  pal6: TVgaPalette6;
  baseIdx: Integer;
  i: Integer;
  r, g, b: Int64;
  qR, qG, qB: Integer;
  intensity: TFixed;
begin
  if ShadeReady then
    Exit;
  BuildVgaPalette6(pal6);
  for baseIdx := 0 to 255 do
  begin
    for i := 0 to SHADE_LEVELS - 1 do
    begin
      if SHADE_LEVELS = 1 then
        intensity := FP_ONE
      else
        intensity := TFixed((Int64(i) * Int64(FP_ONE)) div (SHADE_LEVELS - 1));
      r := (Int64(pal6[baseIdx][0]) * intensity) div FP_ONE;
      g := (Int64(pal6[baseIdx][1]) * intensity) div FP_ONE;
      b := (Int64(pal6[baseIdx][2]) * intensity) div FP_ONE;
      if r < 0 then r := 0;
      if g < 0 then g := 0;
      if b < 0 then b := 0;
      if r > 63 then r := 63;
      if g > 63 then g := 63;
      if b > 63 then b := 63;
      qR := (Integer(r) * 5 + 31) div 63;
      qG := (Integer(g) * 5 + 31) div 63;
      qB := (Integer(b) * 5 + 31) div 63;
      if qR < 0 then qR := 0;
      if qR > 5 then qR := 5;
      if qG < 0 then qG := 0;
      if qG > 5 then qG := 5;
      if qB < 0 then qB := 0;
      if qB > 5 then qB := 5;
      ShadeRamp[baseIdx][i] := 16 + (qR * 36) + (qG * 6) + qB;
    end;
  end;
  ShadeReady := True;
end;

procedure BuildVgaPalette6(out Pal: TVgaPalette6);
var
  i, r, g, b : Integer;
  idx        : Integer;
  c          : Byte;
begin
  idx := 0;
  for i := 0 to 15 do
  begin
    Pal[idx][0] := VGA_BASE_COLORS[i][0];
    Pal[idx][1] := VGA_BASE_COLORS[i][1];
    Pal[idx][2] := VGA_BASE_COLORS[i][2];
    Inc(idx);
  end;

  for r := 0 to 5 do
    for g := 0 to 5 do
      for b := 0 to 5 do
      begin
        Pal[idx][0] := VGA_CUBE_STEPS[r];
        Pal[idx][1] := VGA_CUBE_STEPS[g];
        Pal[idx][2] := VGA_CUBE_STEPS[b];
        Inc(idx);
      end;

  for i := 0 to 23 do
  begin
    c := (i * 63) div 23;
    Pal[idx][0] := c;
    Pal[idx][1] := c;
    Pal[idx][2] := c;
    Inc(idx);
  end;
end;

procedure BuildVgaPalette32(out Pal: TVgaPalette32);
var
  pal6 : TVgaPalette6;
  i    : Integer;
  r8   : Cardinal;
  g8   : Cardinal;
  b8   : Cardinal;
begin
  BuildVgaPalette6(pal6);
  for i := 0 to 255 do
  begin
    r8 := (Cardinal(pal6[i][0]) * 255) div 63;
    g8 := (Cardinal(pal6[i][1]) * 255) div 63;
    b8 := (Cardinal(pal6[i][2]) * 255) div 63;
    Pal[i] := $FF000000 or (r8 shl 16) or (g8 shl 8) or b8;
  end;
end;

function ShadeColor(Base: Byte; Intensity: TFixed): Byte;
var
  level: Integer;
begin
  EnsureShadeRamp;

  if Intensity <= 0 then
    Exit(ShadeRamp[Base][0]);
  if Intensity >= FP_ONE then
    Exit(ShadeRamp[Base][SHADE_LEVELS - 1]);

  level := Integer((Int64(Intensity) * Int64(SHADE_LEVELS - 1) + (FP_ONE div 2)) div FP_ONE);
  if level < 0 then level := 0;
  if level > SHADE_LEVELS - 1 then level := SHADE_LEVELS - 1;
  Result := ShadeRamp[Base][level];
end;

function ShadeRowPtr(Base: Byte): PByte;
begin
  EnsureShadeRamp;
  Result := @ShadeRamp[Base][0];
end;

end.
