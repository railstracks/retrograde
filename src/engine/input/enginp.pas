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

  State := CurrentState;
end;

end.
