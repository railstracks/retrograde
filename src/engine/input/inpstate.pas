unit InpState;

{$MODE OBJFPC}

interface

const
  MAX_AXES    = 16;
  MAX_BUTTONS = 32;

  BTN_UP     = 0;
  BTN_DOWN   = 1;
  BTN_LEFT   = 2;
  BTN_RIGHT  = 3;
  BTN_ENTER  = 4;
  BTN_ESCAPE = 5;

  BTN_COUNT  = 6;

type
  TAxisState = record
    Value   : SmallInt;  // raw value
    Present : Boolean;
  end;

  TButtonState = record
    Pressed : Boolean;
    Present : Boolean;
  end;

  TInpState = record
    AxisCount   : Integer;
    ButtonCount : Integer;
    Axes        : array[0..MAX_AXES-1] of TAxisState;
    Buttons     : array[0..MAX_BUTTONS-1] of TButtonState;
  end;

procedure ClearInpState(var State: TInpState);

implementation

procedure ClearInpState(var State: TInpState);
var
  i: Integer;
begin
  State.AxisCount := 0;
  State.ButtonCount := 0;

  for i := 0 to MAX_AXES-1 do
  begin
    State.Axes[i].Value := 0;
    State.Axes[i].Present := False;
  end;

  for i := 0 to MAX_BUTTONS-1 do
  begin
    State.Buttons[i].Pressed := False;
    State.Buttons[i].Present := False;
  end;
end;

end.
