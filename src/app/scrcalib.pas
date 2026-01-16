unit ScrCalib;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState;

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

    procedure UpdateCalibration(const Input: TInpState);
    procedure DrawAxisBar(x, y, w: Integer; value, min, max: SmallInt);
  public
    procedure Enter; override;
    procedure Update(const Input: TInpState); override;
    procedure Render; override;
  end;

implementation

uses
  Crt;   { screen only }

{ ---------------- Lifecycle ---------------- }

procedure TCalibrationScreen.Enter;
var
  i: Integer;
begin
  CursorOff;
  FocusedAxis := 0;
  AxisCount := 0;

  for i := 0 to MAX_AXES-1 do
  begin
    AxisCal[i].Min := 0;
    AxisCal[i].Max := 0;
    AxisCal[i].IsCalibrating := False;
    AxisCal[i].HasCalibration := False;
  end;

  ClrScr;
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
  LastInput := Input;   { snapshot }
  AxisCount := Input.AxisCount;

  { Navigate axes }
  if Input.Buttons[BTN_UP].Pressed then
    if not AxisCal[FocusedAxis].IsCalibrating then
      if FocusedAxis > 0 then
        Dec(FocusedAxis);

  if Input.Buttons[BTN_DOWN].Pressed then
    if not AxisCal[FocusedAxis].IsCalibrating then
      if FocusedAxis < AxisCount - 1 then
        Inc(FocusedAxis);

  { Toggle calibration }
  if Input.Buttons[BTN_ENTER].Pressed then
    AxisCal[FocusedAxis].IsCalibrating :=
      not AxisCal[FocusedAxis].IsCalibrating;

  { Exit calibration screen }
  if Input.Buttons[BTN_ESCAPE].Pressed then
    Leave;  { screen manager / app handles actual exit }

  { Handle calibration }
  if (FocusedAxis < AxisCount) and AxisCal[FocusedAxis].IsCalibrating then
    UpdateCalibration(Input);
end;

{ ---------------- Render ---------------- }

procedure TCalibrationScreen.DrawAxisBar(
  x, y, w: Integer; value, min, max: SmallInt);
var
  pos, i: Integer;
begin
  if max = min then
    pos := w div 2
  else
    pos := (LongInt(value - min) * w) div (max - min);

  if pos < 0 then pos := 0;
  if pos > w then pos := w;

  GotoXY(x, y);
  Write('[');
  for i := 0 to w - 1 do
  begin
    if i = pos then
      Write('|')
    else
      Write('=');
  end;
  Write(']');
end;

procedure TCalibrationScreen.Render;
var
  i, row: Integer;
begin
  ClrScr;
  GotoXY(1, 1);
  Write('Joystick Axis Calibration');
  GotoXY(1, 2);
  Write('Use Up/Down to select, Enter to calibrate, ESC to exit');

  row := 4;

  if AxisCount = 0 then
  begin
    GotoXY(1, 4);
    Write('No joystick axes detected.');
    Exit;
  end;

  for i := 0 to AxisCount - 1 do
  begin
    GotoXY(1, row);

    if i = FocusedAxis then
      TextColor(LightCyan)
    else
      TextColor(White);

    Write('Axis ', i:2, ' ');

    if AxisCal[i].HasCalibration then
      DrawAxisBar(10, row, 20,
        LastInput.Axes[i].Value,
        AxisCal[i].Min,
        AxisCal[i].Max)
    else
      DrawAxisBar(10, row, 20,
        LastInput.Axes[i].Value,
        -32768,
        32767);

    GotoXY(35, row);
    if AxisCal[i].IsCalibrating then
      Write('[CAL] ', LastInput.Axes[i].Value:6)
    else
      Write('     ');

    Inc(row);
  end;

  TextColor(White);
end;

end.
