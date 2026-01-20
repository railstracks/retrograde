unit ScrDem2D;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState,
  Render,
  RendCfg,
  EngState;

type
  TDemo2DScreen = class(TScreen)
  private
    X, Y     : Integer;
    VX, VY   : Integer;
    Frame    : LongInt;
    SurfW    : Integer;
    SurfH    : Integer;
  public
    constructor Create; override;

    procedure Enter; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

implementation

const
  DIGIT_W = 6;
  DIGIT_H = 10;
  DIGIT_SPACING = 2;

  SEG_A = 1 shl 0;
  SEG_B = 1 shl 1;
  SEG_C = 1 shl 2;
  SEG_D = 1 shl 3;
  SEG_E = 1 shl 4;
  SEG_F = 1 shl 5;
  SEG_G = 1 shl 6;

const
  DIGIT_MASKS : array[0..9] of Byte = (
    SEG_A or SEG_B or SEG_C or SEG_D or SEG_E or SEG_F,         { 0 }
    SEG_B or SEG_C,                                             { 1 }
    SEG_A or SEG_B or SEG_G or SEG_E or SEG_D,                  { 2 }
    SEG_A or SEG_B or SEG_G or SEG_C or SEG_D,                  { 3 }
    SEG_F or SEG_G or SEG_B or SEG_C,                           { 4 }
    SEG_A or SEG_F or SEG_G or SEG_C or SEG_D,                  { 5 }
    SEG_A or SEG_F or SEG_G or SEG_E or SEG_C or SEG_D,         { 6 }
    SEG_A or SEG_B or SEG_C,                                    { 7 }
    SEG_A or SEG_B or SEG_C or SEG_D or SEG_E or SEG_F or SEG_G, { 8 }
    SEG_A or SEG_B or SEG_C or SEG_D or SEG_F or SEG_G          { 9 }
  );

procedure DrawDigit(
  const R: IBasic2DRender;
  X, Y: Integer;
  Digit: Integer;
  Color: Byte
);
var
  mask : Byte;
  h2   : Integer;
begin
  if (Digit < 0) or (Digit > 9) then
    Exit;

  mask := DIGIT_MASKS[Digit];
  h2 := DIGIT_H div 2;

  if (mask and SEG_A) <> 0 then
    R.FillRect(X + 1, Y, DIGIT_W - 2, 1, Color);
  if (mask and SEG_B) <> 0 then
    R.FillRect(X + DIGIT_W - 1, Y + 1, 1, h2 - 1, Color);
  if (mask and SEG_C) <> 0 then
    R.FillRect(X + DIGIT_W - 1, Y + h2 + 1, 1, h2 - 1, Color);
  if (mask and SEG_D) <> 0 then
    R.FillRect(X + 1, Y + DIGIT_H - 1, DIGIT_W - 2, 1, Color);
  if (mask and SEG_E) <> 0 then
    R.FillRect(X, Y + h2 + 1, 1, h2 - 1, Color);
  if (mask and SEG_F) <> 0 then
    R.FillRect(X, Y + 1, 1, h2 - 1, Color);
  if (mask and SEG_G) <> 0 then
    R.FillRect(X + 1, Y + h2, DIGIT_W - 2, 1, Color);
end;

procedure DrawXChar(
  const R: IBasic2DRender;
  X, Y: Integer;
  Color: Byte
);
begin
  R.Line(X, Y, X + DIGIT_W - 1, Y + DIGIT_H - 1, Color);
  R.Line(X + DIGIT_W - 1, Y, X, Y + DIGIT_H - 1, Color);
end;

procedure DrawNumber(
  const R: IBasic2DRender;
  X, Y: Integer;
  Value: Integer;
  Color: Byte;
  out NextX: Integer
);
var
  digits : array[0..9] of Integer;
  count  : Integer;
  v      : Integer;
  i      : Integer;
begin
  v := Value;
  count := 0;

  if v = 0 then
  begin
    digits[0] := 0;
    count := 1;
  end
  else
  begin
    while (v > 0) and (count < Length(digits)) do
    begin
      digits[count] := v mod 10;
      v := v div 10;
      Inc(count);
    end;
  end;

  for i := count - 1 downto 0 do
  begin
    DrawDigit(R, X, Y, digits[i], Color);
    X := X + DIGIT_W + DIGIT_SPACING;
  end;

  NextX := X;
end;

procedure DrawModeOverlay(const R: IBasic2DRender);
var
  x, y : Integer;
  w, h : Integer;
  bpp  : Integer;
  svga : Integer;
  vbe  : Integer;
  m0100 : Integer;
  m0101 : Integer;
  next : Integer;
  s    : String;
  code : Integer;
begin
  s := StateGetString('VIDEOMODE_W', '');
  Val(s, w, code);
  if code <> 0 then
    w := R.Surface.Width;

  s := StateGetString('VIDEOMODE_H', '');
  Val(s, h, code);
  if code <> 0 then
    h := R.Surface.Height;

  s := StateGetString('VIDEOMODE_BPP', '');
  Val(s, bpp, code);
  if code <> 0 then
    bpp := 0;

  s := StateGetString('SVGA_AVAILABLE', '');
  Val(s, svga, code);
  if code <> 0 then
    svga := 0;

  s := StateGetString('VBE_OK', '');
  Val(s, vbe, code);
  if code <> 0 then
    vbe := 0;

  s := StateGetString('VBE_MODE_0100', '');
  Val(s, m0100, code);
  if code <> 0 then
    m0100 := 0;

  s := StateGetString('VBE_MODE_0101', '');
  Val(s, m0101, code);
  if code <> 0 then
    m0101 := 0;

  x := 12;
  y := 12;

  DrawNumber(R, x, y, w, 15, next);
  DrawXChar(R, next, y, 15);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, h, 15, next);
  DrawXChar(R, next, y, 15);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, bpp, 15, next);

  y := y + DIGIT_H + 6;
  DrawNumber(R, x, y, svga, 10, next);

  y := y + DIGIT_H + 4;
  DrawNumber(R, x, y, vbe, 11, next);
  DrawXChar(R, next, y, 11);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, m0100, 11, next);
  DrawXChar(R, next, y, 11);
  DrawNumber(R, next + DIGIT_W + DIGIT_SPACING, y, m0101, 11, next);
end;

{ ---------------- Lifecycle ---------------- }

constructor TDemo2DScreen.Create;
begin
  inherited Create;
end;

procedure TDemo2DScreen.Enter;
var
  desc : TSurfaceDesc;
begin
  desc := GetBasic2DSize;
  SurfW := desc.Width;
  SurfH := desc.Height;

  { Initial position and velocity }
  X := 40;
  Y := 40;
  VX := 2;
  VY := 1;
  Frame := 0;
end;

{ ---------------- Update ---------------- }

procedure TDemo2DScreen.Update(const Input: TInpState);
var
  w, h : Integer;
begin
  Inc(Frame);

  { Move box }
  X := X + VX;
  Y := Y + VY;

  { Bounce against screen edges }
  w := SurfW;
  h := SurfH;
  if (X < 0) or (X > w - 40) then
    VX := -VX;

  if (Y < 0) or (Y > h - 40) then
    VY := -VY;
end;

{ ---------------- Rendering ---------------- }

procedure TDemo2DScreen.RenderBasic2D(const R: IBasic2DRender);
var
  cx, cy : Integer;
  w, h   : Integer;
begin
  { Clear background }
  R.Clear(0);  { black }

  { Center crosshair }
  w := R.Surface.Width;
  h := R.Surface.Height;
  cx := w div 2;
  cy := h div 2;
  R.Line(cx - 20, cy, cx + 20, cy, 8);  { dark gray }
  R.Line(cx, cy - 20, cx, cy + 20, 8);

  { Animated box }
  R.FillRect(X, Y, 40, 40, 4);  { red }
  R.Rect(X, Y, 40, 40, 15);     { white outline }

  { Decorative frame }
  R.Rect(10, 10, w - 20, h - 20, 7);

  { Simple animation cue }
  if (Frame and 16) <> 0 then
    R.Line(0, 0, w - 1, h - 1, 2);  { green diagonal }

  { Mode overlay }
  DrawModeOverlay(R);
end;

end.
