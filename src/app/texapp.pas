unit TexApp;

{$MODE OBJFPC}

interface

procedure AppTex;

implementation

uses
  AppFrame,
  AppPerf,
  EngInp,
  InpState,
  Render,
  ScrMgr,
  ScrTex,
  Screen;

const
  JOY_AXES_ENABLED = False;
  JOY_AXIS_POLL_FRAMES = 5;
  JOY_BUTTONS_ENABLED = False;

procedure AppTex;
var
  Input: TInpState;
  frameStart: QWord;
begin
  SetRenderMode(rmBasic2D);
  SetJoystickAxesEnabled(JOY_AXES_ENABLED);
  SetJoystickAxisPollInterval(JOY_AXIS_POLL_FRAMES);
  SetJoystickButtonsEnabled(JOY_BUTTONS_ENABLED);
  PerfInit;
  SetScreen(TTexScreen.Create);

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
