unit HelloApp;

{$MODE OBJFPC}

interface

procedure AppMain;

implementation

uses
  Crt,
  EngInp,
  InpState,
  ScrMgr,
  ScrCalib;

procedure AppMain;
var
  Input : TInpState;
begin
  CursorOff;
  ClrScr;

  TextColor(White);
  GotoXY(1,1);
  Flush(Output);

  { Set initial screen }
  SetScreen(TCalibrationScreen.Create);

  { Main loop }
  repeat
    InputPoll(Input);

    UpdateCurrentScreen(Input);
    RenderCurrentScreen;
    Flush(Output);

    Delay(20);

    { Engine-level exit condition }
    if Input.Buttons[BTN_ESCAPE].Pressed then
      Break;

  until False;

  ClearScreen;
  ClrScr;
  CursorOn;
end;

end.
