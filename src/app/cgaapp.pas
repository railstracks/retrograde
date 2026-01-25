unit CgaApp;

{$MODE OBJFPC}

interface

procedure AppCGA;

implementation

uses
  Crt,
  AppFrame,
  EngInp,
  InpState,
  Render,
  ScrMgr,
  ScrDem2D,
  Screen;

procedure AppCGA;
var
  Input: TInpState;
  frameStart: QWord;
begin
  SetRenderMode(rmBasic2D);
  SetScreen(TDemo2DScreen.Create);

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
