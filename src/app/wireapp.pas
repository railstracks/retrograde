unit WireApp;

{$MODE OBJFPC}

interface

procedure AppWire;

implementation

uses
  Crt,
  AppFrame,
  EngInp,
  InpState,
  Render,
  ScrMgr,
  ScrWire,
  Screen;

procedure AppWire;
var
  Input: TInpState;
  frameStart: QWord;
begin
  SetRenderMode(rmBasic2D);
  SetScreen(TWireScreen.Create);

  repeat
    FrameLimiterStart(frameStart);
    InputPoll(Input);

    UpdateCurrentScreen(Input);
    RenderCurrentScreen;

    FrameLimiterEnd(frameStart);
    if Input.Buttons[BTN_ESCAPE].Pressed then
      Break;
  until False;

  ClearScreen;
end;

end.
