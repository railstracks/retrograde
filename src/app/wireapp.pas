unit WireApp;

{$MODE OBJFPC}

interface

procedure AppWire;

implementation

uses
  Crt,
  EngInp,
  InpState,
  Render,
  ScrMgr,
  ScrWire,
  Screen;

procedure AppWire;
var
  Input: TInpState;
begin
  SetRenderMode(rmBasic2D);
  SetScreen(TWireScreen.Create);

  repeat
    InputPoll(Input);

    UpdateCurrentScreen(Input);
    RenderCurrentScreen;

    Delay(20);
    if Input.Buttons[BTN_ESCAPE].Pressed then
      Break;
  until False;

  ClearScreen;
end;

end.
