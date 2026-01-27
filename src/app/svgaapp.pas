unit SvgaApp;

{$MODE OBJFPC}

interface

procedure AppSVGA;

implementation

uses
  Crt,
  AppFrame,
  AppPerf,
  EngInp,
  InpState,
  Render,
  ScrMgr,
  ScrCalib,
  ScrDem2D,
  Screen;

type
  TScreenID = (
    sidCalibrate,
    sidDemo2D
  );

const
  ScreenCount = 2;

function CreateScreen(ID: TScreenID): TScreen;
begin
  case ID of
    sidCalibrate: Result := TCalibrationScreen.Create;
    sidDemo2D:    Result := TDemo2DScreen.Create;
  else
    Result := nil;
  end;
end;

procedure AppSVGA;
var
  Input        : TInpState;
  CurrentID    : TScreenID;
  PrevLeft     : Boolean;
  PrevRight    : Boolean;
  frameStart   : QWord;
begin
  { Global render mode for this app }
  SetRenderMode(rmBasic2D);
  PerfInit;

  { Initial screen }
  CurrentID := sidCalibrate;
  SetScreen(CreateScreen(CurrentID));

  PrevLeft  := False;
  PrevRight := False;

  { Main loop }
  repeat
    PerfFrameStart;
    FrameLimiterStart(frameStart);
    InputPoll(Input);
    PerfMarkInput;
    PerfHandleInput(Input);

    { -------- Screen switching (edge-triggered) -------- }

    if Input.Buttons[BTN_LEFT].Pressed and not PrevLeft then
    begin
      if Ord(CurrentID) > 0 then
        Dec(CurrentID)
      else
        CurrentID := TScreenID(ScreenCount - 1);

      SetScreen(CreateScreen(CurrentID));
    end;

    if Input.Buttons[BTN_RIGHT].Pressed and not PrevRight then
    begin
      if Ord(CurrentID) < ScreenCount - 1 then
        Inc(CurrentID)
      else
        CurrentID := TScreenID(0);

      SetScreen(CreateScreen(CurrentID));
    end;

    PrevLeft  := Input.Buttons[BTN_LEFT].Pressed;
    PrevRight := Input.Buttons[BTN_RIGHT].Pressed;

    { -------- Update + Render -------- }

    UpdateCurrentScreen(Input);
    PerfMarkUpdate;
    RenderCurrentScreen;
    PerfMarkRender;

    FrameLimiterEnd(frameStart);
    PerfFrameEnd;

    { -------- Global exit -------- }

    if Input.Buttons[BTN_ESCAPE].Pressed then
      Break;

  until False;

  ClearScreen;
end;

end.
