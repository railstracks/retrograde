unit Palette;

{$MODE OBJFPC}

interface

type
  TVgaPalette6  = array[0..255, 0..2] of Byte;
  TVgaPalette32 = array[0..255] of Cardinal;

procedure BuildVgaPalette6(out Pal: TVgaPalette6);
procedure BuildVgaPalette32(out Pal: TVgaPalette32);

implementation

const
  VGA_BASE_COLORS: array[0..15, 0..2] of Byte = (
    (0, 0, 0), (0, 0, 42), (0, 42, 0), (0, 42, 42),
    (42, 0, 0), (42, 0, 42), (42, 21, 0), (42, 42, 42),
    (21, 21, 21), (21, 21, 63), (21, 63, 21), (21, 63, 63),
    (63, 21, 21), (63, 21, 63), (63, 63, 21), (63, 63, 63)
  );
  VGA_CUBE_STEPS: array[0..5] of Byte = (0, 12, 24, 36, 48, 63);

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

end.
