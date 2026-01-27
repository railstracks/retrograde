unit InpState;

{$MODE OBJFPC}

interface

const
  MAX_AXES    = 16;
  MAX_BUTTONS = 128;

  { Engine button IDs. Input backends map key codes to these. }
  BTN_UP     = 0;
  BTN_DOWN   = 1;
  BTN_LEFT   = 2;
  BTN_RIGHT  = 3;
  BTN_ENTER  = 4;
  BTN_ESCAPE = 5;

  BTN_TAB       = 6;
  BTN_BACKSPACE = 7;
  BTN_SPACE     = 8;

  BTN_HOME     = 9;
  BTN_END      = 10;
  BTN_PAGEUP   = 11;
  BTN_PAGEDOWN = 12;
  BTN_INSERT   = 13;
  BTN_DELETE   = 14;

  BTN_F1  = 15;
  BTN_F2  = 16;
  BTN_F3  = 17;
  BTN_F4  = 18;
  BTN_F5  = 19;
  BTN_F6  = 20;
  BTN_F7  = 21;
  BTN_F8  = 22;
  BTN_F9  = 23;
  BTN_F10 = 24;
  BTN_F11 = 25;
  BTN_F12 = 26;

  BTN_0 = 27;
  BTN_1 = 28;
  BTN_2 = 29;
  BTN_3 = 30;
  BTN_4 = 31;
  BTN_5 = 32;
  BTN_6 = 33;
  BTN_7 = 34;
  BTN_8 = 35;
  BTN_9 = 36;

  BTN_A = 37;
  BTN_B = 38;
  BTN_C = 39;
  BTN_D = 40;
  BTN_E = 41;
  BTN_F = 42;
  BTN_G = 43;
  BTN_H = 44;
  BTN_I = 45;
  BTN_J = 46;
  BTN_K = 47;
  BTN_L = 48;
  BTN_M = 49;
  BTN_N = 50;
  BTN_O = 51;
  BTN_P = 52;
  BTN_Q = 53;
  BTN_R = 54;
  BTN_S = 55;
  BTN_T = 56;
  BTN_U = 57;
  BTN_V = 58;
  BTN_W = 59;
  BTN_X = 60;
  BTN_Y = 61;
  BTN_Z = 62;

  BTN_MINUS      = 63;  { - }
  BTN_EQUALS     = 64;  { = }
  BTN_LBRACKET   = 65;  { [ }
  BTN_RBRACKET   = 66;  { ] }
  BTN_BACKSLASH  = 67;  { \ }
  BTN_SEMICOLON  = 68;  { ; }
  BTN_APOSTROPHE = 69;  { ' }
  BTN_GRAVE      = 70;  { ` }
  BTN_COMMA      = 71;  { , }
  BTN_PERIOD     = 72;  { . }
  BTN_SLASH      = 73;  { / }

  BTN_CTRL  = 74;
  BTN_SHIFT = 75;
  BTN_ALT   = 76;

  BTN_COUNT  = 77;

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
