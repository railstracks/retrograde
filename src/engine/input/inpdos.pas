unit InpDOS;

{$MODE OBJFPC}

interface

uses
  InpState;

procedure Init;
procedure Shutdown;
procedure Poll(var State: TInpState);
procedure PollAxes(var State: TInpState);
procedure PollButtons(var State: TInpState);

implementation

{$IFDEF GO32V2}
uses
  Dos;
{$ENDIF}

const
  JOY_PORT = $201;

{$IFDEF GO32V2}

function ReadJoyPort: Byte;
begin
  ReadJoyPort := Port[JOY_PORT];
end;

procedure ReadJoystickAxes(var Axes: array of Integer);
var
  i       : Word;
  portVal : Byte;
begin
  Axes[0] := 0; // J1 X
  Axes[1] := 0; // J1 Y
  Axes[2] := 0; // J2 X
  Axes[3] := 0; // J2 Y

  { Reset joystick counters }
  Port[JOY_PORT] := 0;

  for i := 1 to 65535 do
  begin
    portVal := ReadJoyPort;

    if (portVal and $01) <> 0 then Inc(Axes[0]);
    if (portVal and $02) <> 0 then Inc(Axes[1]);
    if (portVal and $04) <> 0 then Inc(Axes[2]);
    if (portVal and $08) <> 0 then Inc(Axes[3]);

    { Stop once all axes finished charging }
    if (portVal and $0F) = 0 then
      Break;
  end;
end;

function ReadJoystickButtons: Byte;
begin
  ReadJoystickButtons := ReadJoyPort and $F0;
end;

{$ENDIF}

procedure Init;
begin
  { No explicit init required for DOS gameport }
end;

procedure Shutdown;
begin
end;

procedure Poll(var State: TInpState);
begin
  PollAxes(State);
  PollButtons(State);
end;

procedure PollAxes(var State: TInpState);
{$IFDEF GO32V2}
var
  Axes    : array[0..3] of Integer;
  i       : Integer;
{$ENDIF}
begin
{$IFDEF GO32V2}

  ReadJoystickAxes(Axes);

  for i := 0 to 3 do
  begin
    State.Axes[i].Value := Axes[i];
    State.Axes[i].Present := True;
  end;

  State.AxisCount := 4;

{$ENDIF}
end;

procedure PollButtons(var State: TInpState);
{$IFDEF GO32V2}
var
  Buttons : Byte;
  i       : Integer;
{$ENDIF}
begin
{$IFDEF GO32V2}
  Buttons := ReadJoystickButtons;

  for i := 0 to 3 do
  begin
    State.Buttons[i].Pressed := (Buttons and (1 shl (i + 4))) = 0;
    State.Buttons[i].Present := True;
  end;

  State.ButtonCount := 4;
{$ENDIF}
end;

end.
