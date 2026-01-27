unit EngInp;

{$MODE OBJFPC}

interface

uses
  InpKey, InpState;

procedure InputInit;
procedure InputShutdown;
procedure InputPoll(var State: TInpState);
procedure SetJoystickAxesEnabled(Enabled: Boolean);
procedure SetJoystickAxisPollInterval(Frames: Integer);
function GetJoystickAxesEnabled: Boolean;
function GetJoystickAxisPollInterval: Integer;
procedure SetJoystickButtonsEnabled(Enabled: Boolean);
function GetJoystickButtonsEnabled: Boolean;

const
  DEFAULT_JOYSTICK_AXES_ENABLED = True;
  DEFAULT_JOYSTICK_AXIS_POLL_FRAMES = 5;
  DEFAULT_JOYSTICK_BUTTONS_ENABLED = True;

implementation

{$IFDEF GO32V2}
uses
  InpDOS,
  Go32;
{$ELSE}
  {$IFDEF LINUX}
  uses
    InpLinux;
  {$ENDIF}
{$ENDIF}

var
  CurrentState : TInpState;   { THE ONLY ONE }
  JoystickAxesEnabled : Boolean = DEFAULT_JOYSTICK_AXES_ENABLED;
  JoystickAxisPollInterval : Integer = DEFAULT_JOYSTICK_AXIS_POLL_FRAMES;
  JoystickAxisPollCounter : Integer = 0;
  JoystickButtonsEnabled : Boolean = DEFAULT_JOYSTICK_BUTTONS_ENABLED;
  JoystickAxesConfigured : Boolean = False;
  JoystickAxisPollConfigured : Boolean = False;
  JoystickButtonsConfigured : Boolean = False;

procedure InputInit;
begin
  ClearInpState(CurrentState);
  KeyInit;
  if not JoystickAxesConfigured then
    JoystickAxesEnabled := DEFAULT_JOYSTICK_AXES_ENABLED;
  if not JoystickAxisPollConfigured then
    JoystickAxisPollInterval := DEFAULT_JOYSTICK_AXIS_POLL_FRAMES;
  if not JoystickButtonsConfigured then
    JoystickButtonsEnabled := DEFAULT_JOYSTICK_BUTTONS_ENABLED;
  JoystickAxisPollCounter := 0;

{$IFDEF GO32V2}
  InpDOS.Init;
{$ELSE}
  {$IFDEF LINUX}
  InpLinux.Init;
  {$ENDIF}
{$ENDIF}
end;

procedure SetJoystickAxesEnabled(Enabled: Boolean);
var
  i: Integer;
begin
  JoystickAxesConfigured := True;
  JoystickAxesEnabled := Enabled;
  if not Enabled then
  begin
    JoystickAxisPollCounter := 0;
    CurrentState.AxisCount := 0;
    for i := 0 to MAX_AXES - 1 do
    begin
      CurrentState.Axes[i].Value := 0;
      CurrentState.Axes[i].Present := False;
    end;
  end;
end;

procedure SetJoystickAxisPollInterval(Frames: Integer);
begin
  JoystickAxisPollConfigured := True;
  if Frames < 1 then
    JoystickAxisPollInterval := 1
  else
    JoystickAxisPollInterval := Frames;
end;

function GetJoystickAxesEnabled: Boolean;
begin
  Result := JoystickAxesEnabled;
end;

function GetJoystickAxisPollInterval: Integer;
begin
  Result := JoystickAxisPollInterval;
end;

procedure SetJoystickButtonsEnabled(Enabled: Boolean);
var
  i: Integer;
begin
  JoystickButtonsConfigured := True;
  JoystickButtonsEnabled := Enabled;
  if not Enabled then
  begin
    for i := 0 to 3 do
    begin
      CurrentState.Buttons[i].Pressed := False;
      CurrentState.Buttons[i].Present := False;
    end;
  end;
end;

function GetJoystickButtonsEnabled: Boolean;
begin
  Result := JoystickButtonsEnabled;
end;

procedure InputShutdown;
begin
  KeyShutdown;

{$IFDEF GO32V2}
  InpDOS.Shutdown;
{$ELSE}
  {$IFDEF LINUX}
  InpLinux.Shutdown;
  {$ENDIF}
{$ENDIF}
end;

procedure InputPoll(var State: TInpState);
var
  i: Integer;
  ctrlDown: Boolean;
  shiftDown: Boolean;
  altDown: Boolean;
{$IFDEF GO32V2}
  kbFlags: Byte;
{$ENDIF}
begin
  { --- poll platform backend first --- }
{$IFDEF GO32V2}
  if JoystickButtonsEnabled then
    InpDOS.PollButtons(CurrentState)
  else
  begin
    for i := 0 to 3 do
    begin
      CurrentState.Buttons[i].Pressed := False;
      CurrentState.Buttons[i].Present := False;
    end;
  end;
  if JoystickAxesEnabled then
  begin
    Inc(JoystickAxisPollCounter);
    if JoystickAxisPollCounter >= JoystickAxisPollInterval then
    begin
      InpDOS.PollAxes(CurrentState);
      JoystickAxisPollCounter := 0;
    end;
  end
  else
  begin
    JoystickAxisPollCounter := 0;
    CurrentState.AxisCount := 0;
    for i := 0 to 3 do
    begin
      CurrentState.Axes[i].Value := 0;
      CurrentState.Axes[i].Present := False;
    end;
  end;
{$ELSE}
  {$IFDEF LINUX}
  InpLinux.Poll(CurrentState);
  {$ENDIF}
{$ENDIF}

  { --- poll keyboard --- }
  KeyPoll;

  { --- map keyboard to engine buttons (DO NOT wipe others) --- }

  { Up }
  CurrentState.Buttons[BTN_UP].Pressed :=
    InpKey.IsDown(#72);
  CurrentState.Buttons[BTN_UP].Present := True;

  { Down }
  CurrentState.Buttons[BTN_DOWN].Pressed :=
    InpKey.IsDown(#80);
  CurrentState.Buttons[BTN_DOWN].Present := True;

  { Left }
  CurrentState.Buttons[BTN_LEFT].Pressed :=
    InpKey.IsDown(#75);
  CurrentState.Buttons[BTN_LEFT].Present := True;

  { Right }
  CurrentState.Buttons[BTN_RIGHT].Pressed :=
    InpKey.IsDown(#77);
  CurrentState.Buttons[BTN_RIGHT].Present := True;

  { Enter }
  CurrentState.Buttons[BTN_ENTER].Pressed :=
    InpKey.IsDown(#13);
  CurrentState.Buttons[BTN_ENTER].Present := True;

  { Escape }
  CurrentState.Buttons[BTN_ESCAPE].Pressed :=
    InpKey.IsDown(#27);
  CurrentState.Buttons[BTN_ESCAPE].Present := True;

  { Digits }
  CurrentState.Buttons[BTN_0].Pressed :=
    InpKey.IsDown('0');
  CurrentState.Buttons[BTN_0].Present := True;

  CurrentState.Buttons[BTN_1].Pressed :=
    InpKey.IsDown('1');
  CurrentState.Buttons[BTN_1].Present := True;

  CurrentState.Buttons[BTN_2].Pressed :=
    InpKey.IsDown('2');
  CurrentState.Buttons[BTN_2].Present := True;

  CurrentState.Buttons[BTN_3].Pressed :=
    InpKey.IsDown('3');
  CurrentState.Buttons[BTN_3].Present := True;

  CurrentState.Buttons[BTN_4].Pressed :=
    InpKey.IsDown('4');
  CurrentState.Buttons[BTN_4].Present := True;

  CurrentState.Buttons[BTN_5].Pressed :=
    InpKey.IsDown('5');
  CurrentState.Buttons[BTN_5].Present := True;

  CurrentState.Buttons[BTN_6].Pressed :=
    InpKey.IsDown('6');
  CurrentState.Buttons[BTN_6].Present := True;

  CurrentState.Buttons[BTN_7].Pressed :=
    InpKey.IsDown('7');
  CurrentState.Buttons[BTN_7].Present := True;

  CurrentState.Buttons[BTN_8].Pressed :=
    InpKey.IsDown('8');
  CurrentState.Buttons[BTN_8].Present := True;

  CurrentState.Buttons[BTN_9].Pressed :=
    InpKey.IsDown('9');
  CurrentState.Buttons[BTN_9].Present := True;

  { Letters }
  CurrentState.Buttons[BTN_A].Pressed :=
    InpKey.IsDown('a') or InpKey.IsDown('A');
  CurrentState.Buttons[BTN_A].Present := True;

  CurrentState.Buttons[BTN_B].Pressed :=
    InpKey.IsDown('b') or InpKey.IsDown('B');
  CurrentState.Buttons[BTN_B].Present := True;

  CurrentState.Buttons[BTN_C].Pressed :=
    InpKey.IsDown('c') or InpKey.IsDown('C');
  CurrentState.Buttons[BTN_C].Present := True;

  CurrentState.Buttons[BTN_D].Pressed :=
    InpKey.IsDown('d') or InpKey.IsDown('D');
  CurrentState.Buttons[BTN_D].Present := True;

  CurrentState.Buttons[BTN_E].Pressed :=
    InpKey.IsDown('e') or InpKey.IsDown('E');
  CurrentState.Buttons[BTN_E].Present := True;

  CurrentState.Buttons[BTN_F].Pressed :=
    InpKey.IsDown('f') or InpKey.IsDown('F');
  CurrentState.Buttons[BTN_F].Present := True;

  CurrentState.Buttons[BTN_G].Pressed :=
    InpKey.IsDown('g') or InpKey.IsDown('G');
  CurrentState.Buttons[BTN_G].Present := True;

  CurrentState.Buttons[BTN_H].Pressed :=
    InpKey.IsDown('h') or InpKey.IsDown('H');
  CurrentState.Buttons[BTN_H].Present := True;

  CurrentState.Buttons[BTN_I].Pressed :=
    InpKey.IsDown('i') or InpKey.IsDown('I');
  CurrentState.Buttons[BTN_I].Present := True;

  CurrentState.Buttons[BTN_J].Pressed :=
    InpKey.IsDown('j') or InpKey.IsDown('J');
  CurrentState.Buttons[BTN_J].Present := True;

  CurrentState.Buttons[BTN_K].Pressed :=
    InpKey.IsDown('k') or InpKey.IsDown('K');
  CurrentState.Buttons[BTN_K].Present := True;

  CurrentState.Buttons[BTN_L].Pressed :=
    InpKey.IsDown('l') or InpKey.IsDown('L');
  CurrentState.Buttons[BTN_L].Present := True;

  CurrentState.Buttons[BTN_M].Pressed :=
    InpKey.IsDown('m') or InpKey.IsDown('M');
  CurrentState.Buttons[BTN_M].Present := True;

  CurrentState.Buttons[BTN_N].Pressed :=
    InpKey.IsDown('n') or InpKey.IsDown('N');
  CurrentState.Buttons[BTN_N].Present := True;

  CurrentState.Buttons[BTN_O].Pressed :=
    InpKey.IsDown('o') or InpKey.IsDown('O');
  CurrentState.Buttons[BTN_O].Present := True;

  CurrentState.Buttons[BTN_P].Pressed :=
    InpKey.IsDown('p') or InpKey.IsDown('P');
  CurrentState.Buttons[BTN_P].Present := True;

  CurrentState.Buttons[BTN_Q].Pressed :=
    InpKey.IsDown('q') or InpKey.IsDown('Q');
  CurrentState.Buttons[BTN_Q].Present := True;

  CurrentState.Buttons[BTN_R].Pressed :=
    InpKey.IsDown('r') or InpKey.IsDown('R');
  CurrentState.Buttons[BTN_R].Present := True;

  CurrentState.Buttons[BTN_S].Pressed :=
    InpKey.IsDown('s') or InpKey.IsDown('S');
  CurrentState.Buttons[BTN_S].Present := True;

  CurrentState.Buttons[BTN_T].Pressed :=
    InpKey.IsDown('t') or InpKey.IsDown('T');
  CurrentState.Buttons[BTN_T].Present := True;

  CurrentState.Buttons[BTN_U].Pressed :=
    InpKey.IsDown('u') or InpKey.IsDown('U');
  CurrentState.Buttons[BTN_U].Present := True;

  CurrentState.Buttons[BTN_V].Pressed :=
    InpKey.IsDown('v') or InpKey.IsDown('V');
  CurrentState.Buttons[BTN_V].Present := True;

  CurrentState.Buttons[BTN_W].Pressed :=
    InpKey.IsDown('w') or InpKey.IsDown('W');
  CurrentState.Buttons[BTN_W].Present := True;

  CurrentState.Buttons[BTN_X].Pressed :=
    InpKey.IsDown('x') or InpKey.IsDown('X');
  CurrentState.Buttons[BTN_X].Present := True;

  CurrentState.Buttons[BTN_Y].Pressed :=
    InpKey.IsDown('y') or InpKey.IsDown('Y');
  CurrentState.Buttons[BTN_Y].Present := True;

  CurrentState.Buttons[BTN_Z].Pressed :=
    InpKey.IsDown('z') or InpKey.IsDown('Z');
  CurrentState.Buttons[BTN_Z].Present := True;

  { Punctuation }
  CurrentState.Buttons[BTN_MINUS].Pressed :=
    InpKey.IsDown('-') or InpKey.IsDown('_');
  CurrentState.Buttons[BTN_MINUS].Present := True;

  CurrentState.Buttons[BTN_EQUALS].Pressed :=
    InpKey.IsDown('=') or InpKey.IsDown('+');
  CurrentState.Buttons[BTN_EQUALS].Present := True;

  CurrentState.Buttons[BTN_LBRACKET].Pressed :=
    InpKey.IsDown('[') or InpKey.IsDown('{');
  CurrentState.Buttons[BTN_LBRACKET].Present := True;

  CurrentState.Buttons[BTN_RBRACKET].Pressed :=
    InpKey.IsDown(']') or InpKey.IsDown('}');
  CurrentState.Buttons[BTN_RBRACKET].Present := True;

  CurrentState.Buttons[BTN_BACKSLASH].Pressed :=
    InpKey.IsDown('\') or InpKey.IsDown('|');
  CurrentState.Buttons[BTN_BACKSLASH].Present := True;

  CurrentState.Buttons[BTN_SEMICOLON].Pressed :=
    InpKey.IsDown(';') or InpKey.IsDown(':');
  CurrentState.Buttons[BTN_SEMICOLON].Present := True;

  CurrentState.Buttons[BTN_APOSTROPHE].Pressed :=
    InpKey.IsDown('''') or InpKey.IsDown('"');
  CurrentState.Buttons[BTN_APOSTROPHE].Present := True;

  CurrentState.Buttons[BTN_GRAVE].Pressed :=
    InpKey.IsDown('`') or InpKey.IsDown('~');
  CurrentState.Buttons[BTN_GRAVE].Present := True;

  CurrentState.Buttons[BTN_COMMA].Pressed :=
    InpKey.IsDown(',') or InpKey.IsDown('<');
  CurrentState.Buttons[BTN_COMMA].Present := True;

  CurrentState.Buttons[BTN_PERIOD].Pressed :=
    InpKey.IsDown('.') or InpKey.IsDown('>');
  CurrentState.Buttons[BTN_PERIOD].Present := True;

  CurrentState.Buttons[BTN_SLASH].Pressed :=
    InpKey.IsDown('/') or InpKey.IsDown('?');
  CurrentState.Buttons[BTN_SLASH].Present := True;

  { Whitespace }
  CurrentState.Buttons[BTN_TAB].Pressed :=
    InpKey.IsDown(#9);
  CurrentState.Buttons[BTN_TAB].Present := True;

  CurrentState.Buttons[BTN_BACKSPACE].Pressed :=
    InpKey.IsDown(#8);
  CurrentState.Buttons[BTN_BACKSPACE].Present := True;

  CurrentState.Buttons[BTN_SPACE].Pressed :=
    InpKey.IsDown(' ');
  CurrentState.Buttons[BTN_SPACE].Present := True;

  { Navigation }
  CurrentState.Buttons[BTN_HOME].Pressed :=
    InpKey.IsDown(#71);
  CurrentState.Buttons[BTN_HOME].Present := True;

  CurrentState.Buttons[BTN_END].Pressed :=
    InpKey.IsDown(#79);
  CurrentState.Buttons[BTN_END].Present := True;

  CurrentState.Buttons[BTN_PAGEUP].Pressed :=
    InpKey.IsDown(#73);
  CurrentState.Buttons[BTN_PAGEUP].Present := True;

  CurrentState.Buttons[BTN_PAGEDOWN].Pressed :=
    InpKey.IsDown(#81);
  CurrentState.Buttons[BTN_PAGEDOWN].Present := True;

  CurrentState.Buttons[BTN_INSERT].Pressed :=
    InpKey.IsDown(#82);
  CurrentState.Buttons[BTN_INSERT].Present := True;

  CurrentState.Buttons[BTN_DELETE].Pressed :=
    InpKey.IsDown(#83);
  CurrentState.Buttons[BTN_DELETE].Present := True;

  { Function keys }
  CurrentState.Buttons[BTN_F1].Pressed :=
    InpKey.IsDown(#59);
  CurrentState.Buttons[BTN_F1].Present := True;

  CurrentState.Buttons[BTN_F2].Pressed :=
    InpKey.IsDown(#60);
  CurrentState.Buttons[BTN_F2].Present := True;

  CurrentState.Buttons[BTN_F3].Pressed :=
    InpKey.IsDown(#61);
  CurrentState.Buttons[BTN_F3].Present := True;

  CurrentState.Buttons[BTN_F4].Pressed :=
    InpKey.IsDown(#62);
  CurrentState.Buttons[BTN_F4].Present := True;

  CurrentState.Buttons[BTN_F5].Pressed :=
    InpKey.IsDown(#63);
  CurrentState.Buttons[BTN_F5].Present := True;

  CurrentState.Buttons[BTN_F6].Pressed :=
    InpKey.IsDown(#64);
  CurrentState.Buttons[BTN_F6].Present := True;

  CurrentState.Buttons[BTN_F7].Pressed :=
    InpKey.IsDown(#65);
  CurrentState.Buttons[BTN_F7].Present := True;

  CurrentState.Buttons[BTN_F8].Pressed :=
    InpKey.IsDown(#66);
  CurrentState.Buttons[BTN_F8].Present := True;

  CurrentState.Buttons[BTN_F9].Pressed :=
    InpKey.IsDown(#67);
  CurrentState.Buttons[BTN_F9].Present := True;

  CurrentState.Buttons[BTN_F10].Pressed :=
    InpKey.IsDown(#68);
  CurrentState.Buttons[BTN_F10].Present := True;

  CurrentState.Buttons[BTN_F11].Pressed :=
    InpKey.IsDown(#133);
  CurrentState.Buttons[BTN_F11].Present := True;

  CurrentState.Buttons[BTN_F12].Pressed :=
    InpKey.IsDown(#134);
  CurrentState.Buttons[BTN_F12].Present := True;

  ctrlDown := False;
  shiftDown := False;
  altDown := False;

{$IFDEF GO32V2}
  kbFlags := 0;
  dosmemget($40, $17, kbFlags, SizeOf(kbFlags));
  shiftDown := (kbFlags and $03) <> 0;
  ctrlDown := (kbFlags and $04) <> 0;
  altDown := (kbFlags and $08) <> 0;
{$ENDIF}

  if not ctrlDown then
  begin
    ctrlDown := InpKey.IsDown(#29);
    if not ctrlDown then
      for i := 1 to 26 do
        if InpKey.IsDown(Char(i)) then
        begin
          ctrlDown := True;
          Break;
        end;
  end;

  if not shiftDown then
    shiftDown := InpKey.IsDown(#42) or InpKey.IsDown(#54);

  if not altDown then
    altDown := InpKey.IsDown(#56);

  CurrentState.Buttons[BTN_CTRL].Pressed := ctrlDown;
  CurrentState.Buttons[BTN_CTRL].Present := True;

  CurrentState.Buttons[BTN_SHIFT].Pressed := shiftDown;
  CurrentState.Buttons[BTN_SHIFT].Present := True;

  CurrentState.Buttons[BTN_ALT].Pressed := altDown;
  CurrentState.Buttons[BTN_ALT].Present := True;

  State := CurrentState;
end;

end.
