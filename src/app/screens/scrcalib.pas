unit ScrCalib;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState,
  Render;

type
  TAxisCalibration = record
    Min, Max       : SmallInt;
    IsCalibrating  : Boolean;
    HasCalibration : Boolean;
  end;

  TCalibrationScreen = class(TScreen)
  private
    FocusedAxis : Integer;
    AxisCal     : array[0..MAX_AXES-1] of TAxisCalibration;
    AxisCount   : Integer;
    LastInput   : TInpState;
    Frame       : LongInt;

    procedure UpdateCalibration(const Input: TInpState);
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

procedure DrawMinus(
  const R: IBasic2DRender;
  X, Y: Integer;
  Color: Byte
);
begin
  R.FillRect(X + 1, Y + (DIGIT_H div 2), DIGIT_W - 2, 1, Color);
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

procedure DrawSignedNumber(
  const R: IBasic2DRender;
  X, Y: Integer;
  Value: Integer;
  Color: Byte
);
var
  next : Integer;
  v    : Integer;
begin
  v := Value;
  if v < 0 then
  begin
    DrawMinus(R, X, Y, Color);
    X := X + DIGIT_W + DIGIT_SPACING;
    v := -v;
  end;

  DrawNumber(R, X, Y, v, Color, next);
end;

procedure DrawAxisSlider(
  const R: IBasic2DRender;
  X, Y, W, H: Integer;
  Value, Min, Max: SmallInt;
  Focused, Calibrating, BlinkOn: Boolean
);
var
  pos : Integer;
  borderColor : Byte;
  markerColor : Byte;
  fillColor   : Byte;
begin
  if W <= 0 then
    Exit;

  if Max = Min then
    pos := W div 2
  else
    pos := (LongInt(Value - Min) * (W - 1)) div (Max - Min);

  if pos < 0 then pos := 0;
  if pos > W - 1 then pos := W - 1;

  if Focused then
    borderColor := 14
  else
    borderColor := 8;

  fillColor := 1;
  markerColor := 15;

  R.FillRect(X, Y, W, H, fillColor);
  R.Rect(X, Y, W, H, borderColor);
  R.Line(X + pos, Y - 2, X + pos, Y + H + 1, markerColor);

  if Calibrating and BlinkOn then
    R.FillRect(X + W + 4, Y, 6, H, 12);
end;

{ ---------------- Lifecycle ---------------- }

constructor TCalibrationScreen.Create;
begin
  inherited Create;
end;

procedure TCalibrationScreen.Enter;
var
  i: Integer;
begin
  FocusedAxis := 0;
  AxisCount := 0;
  Frame := 0;

  for i := 0 to MAX_AXES-1 do
  begin
    AxisCal[i].Min := 0;
    AxisCal[i].Max := 0;
    AxisCal[i].IsCalibrating := False;
    AxisCal[i].HasCalibration := False;
  end;
end;

{ ---------------- Update ---------------- }

procedure TCalibrationScreen.UpdateCalibration(const Input: TInpState);
var
  val: SmallInt;
begin
  val := Input.Axes[FocusedAxis].Value;

  if not AxisCal[FocusedAxis].HasCalibration then
  begin
    AxisCal[FocusedAxis].Min := val;
    AxisCal[FocusedAxis].Max := val;
    AxisCal[FocusedAxis].HasCalibration := True;
  end
  else
  begin
    if val < AxisCal[FocusedAxis].Min then
      AxisCal[FocusedAxis].Min := val;
    if val > AxisCal[FocusedAxis].Max then
      AxisCal[FocusedAxis].Max := val;
  end;
end;

procedure TCalibrationScreen.Update(const Input: TInpState);
begin
  Inc(Frame);

  LastInput := Input;
  AxisCount := Input.AxisCount;
  if AxisCount > MAX_AXES then
    AxisCount := MAX_AXES;

  if (AxisCount > 0) and (FocusedAxis >= AxisCount) then
    FocusedAxis := AxisCount - 1;

  if Input.Buttons[BTN_UP].Pressed then
    if not AxisCal[FocusedAxis].IsCalibrating then
      if FocusedAxis > 0 then
        Dec(FocusedAxis);

  if Input.Buttons[BTN_DOWN].Pressed then
    if not AxisCal[FocusedAxis].IsCalibrating then
      if FocusedAxis < AxisCount - 1 then
        Inc(FocusedAxis);

  if Input.Buttons[BTN_ENTER].Pressed then
    AxisCal[FocusedAxis].IsCalibrating :=
      not AxisCal[FocusedAxis].IsCalibrating;

  if (FocusedAxis < AxisCount) and AxisCal[FocusedAxis].IsCalibrating then
    UpdateCalibration(Input);
end;

{ ---------------- Rendering ---------------- }

procedure TCalibrationScreen.RenderBasic2D(const R: IBasic2DRender);
var
  i, rowY : Integer;
  w, h    : Integer;
  barX    : Integer;
  barW    : Integer;
  barH    : Integer;
  rowGap  : Integer;
  startY  : Integer;
  minVal  : SmallInt;
  maxVal  : SmallInt;
  val     : SmallInt;
  focused : Boolean;
  blinkOn : Boolean;
  valueX  : Integer;
  nextX   : Integer;
begin
  R.Clear(0);

  w := R.Surface.Width;
  h := R.Surface.Height;

  if AxisCount = 0 then
  begin
    R.Rect(20, 20, w - 40, h - 40, 7);
    R.Line(20, 20, w - 21, h - 21, 7);
    R.Line(20, h - 21, w - 21, 20, 7);
    Exit;
  end;

  barX := 32;
  barW := w - 120;
  if barW < 120 then
    barW := w - 80;
  if barW < 80 then
    barW := w - 40;

  barH := 6;
  startY := 24;
  rowGap := (h - startY - 10) div AxisCount;
  if rowGap < 12 then
    rowGap := 12;

  blinkOn := (Frame and 8) <> 0;

  for i := 0 to AxisCount - 1 do
  begin
    rowY := startY + (i * rowGap);
    if rowY + barH + 4 > h then
      Break;

    if AxisCal[i].HasCalibration then
    begin
      minVal := AxisCal[i].Min;
      maxVal := AxisCal[i].Max;
    end
    else
    begin
      minVal := -32768;
      maxVal := 32767;
    end;

    val := LastInput.Axes[i].Value;
    focused := i = FocusedAxis;

    DrawNumber(R, 6, rowY - 2, i, 11, nextX);

    DrawAxisSlider(
      R,
      barX,
      rowY,
      barW,
      barH,
      val,
      minVal,
      maxVal,
      focused,
      AxisCal[i].IsCalibrating,
      blinkOn
    );

    valueX := barX + barW + 10;
    if valueX + ((DIGIT_W + DIGIT_SPACING) * 6) < w then
      DrawSignedNumber(R, valueX, rowY - 2, val, 7);
  end;
end;

end.
