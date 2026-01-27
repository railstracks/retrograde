unit CgaApp;

{$MODE OBJFPC}

interface

procedure AppCGA;

implementation

uses
  Crt,
  AppFrame,
  AppPerf,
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
  PerfInit;
  SetScreen(TDemo2DScreen.Create);

  repeat
    PerfFrameStart;
    FrameLimiterStart(frameStart);
    InputPoll(Input);
    PerfMarkInput;
    PerfHandleInput(Input);

    UpdateCurrentScreen(Input);
    PerfMarkUpdate;
    RenderCurrentScreen;
    PerfMarkRender;

    FrameLimiterEnd(frameStart);
    PerfFrameEnd;
    if Input.Buttons[BTN_ESCAPE].Pressed then
      Break;
  until False;

  ClearScreen;
end;

end.
