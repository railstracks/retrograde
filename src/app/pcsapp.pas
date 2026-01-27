unit PcsApp;

{$MODE OBJFPC}

interface

procedure AppPCS;

implementation

uses
  AppFrame,
  EngInp,
  InpState,
  Render,
  ScrMgr,
  ScrPCS,
  Screen;

procedure AppPCS;
var
  Input: TInpState;
  frameStart: QWord;
begin
  SetRenderMode(rmText);
  SetScreen(TPCSScreen.Create);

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
