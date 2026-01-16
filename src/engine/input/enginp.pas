unit EngInp;

{$MODE OBJFPC}

interface

uses
  InpKey, InpState;

procedure InputInit;
procedure InputShutdown;
procedure InputPoll(var State: TInpState);

implementation

{$IFDEF GO32V2}
uses
  InpDOS;
{$ELSE}
  {$IFDEF LINUX}
  uses
    InpLinux;
  {$ENDIF}
{$ENDIF}

var
  CurrentState : TInpState;   { THE ONLY ONE }

procedure InputInit;
begin
  ClearInpState(CurrentState);
  KeyInit;

{$IFDEF GO32V2}
  InpDOS.Init;
{$ELSE}
  {$IFDEF LINUX}
  InpLinux.Init;
  {$ENDIF}
{$ENDIF}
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
begin
  { --- poll platform backend first --- }
{$IFDEF GO32V2}
  InpDOS.Poll(CurrentState);
{$ELSE}
  {$IFDEF LINUX}
  InpLinux.Poll(CurrentState);
  {$ENDIF}
{$ENDIF}

  { --- poll keyboard --- }
  KeyPoll;

  { --- map keyboard to engine buttons (DO NOT wipe others) --- }

  CurrentState.Buttons[BTN_UP].Pressed :=
    InpKey.IsDown(#72);    { Up arrow }
  CurrentState.Buttons[BTN_UP].Present := True;

  CurrentState.Buttons[BTN_DOWN].Pressed :=
    InpKey.IsDown(#80);    { Down arrow }
  CurrentState.Buttons[BTN_DOWN].Present := True;

  CurrentState.Buttons[BTN_ENTER].Pressed :=
    InpKey.IsDown(#13);    { Enter }
  CurrentState.Buttons[BTN_ENTER].Present := True;

  CurrentState.Buttons[BTN_ESCAPE].Pressed :=
    InpKey.IsDown(#27);    { ESC }
  CurrentState.Buttons[BTN_ESCAPE].Present := True;

  State := CurrentState;
end;

end.
