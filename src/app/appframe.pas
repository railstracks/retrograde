unit AppFrame;

{$MODE OBJFPC}

interface

procedure SetFrameCapFps(Fps: Integer);
procedure FrameLimiterStart(out StartTick: QWord);
procedure FrameLimiterEnd(StartTick: QWord);

implementation

uses
  Crt,
  SysUtils;

var
  FrameCapMs: QWord;

procedure SetFrameCapFps(Fps: Integer);
begin
  if Fps <= 0 then
    FrameCapMs := 0
  else
    FrameCapMs := 1000 div QWord(Fps);
end;

procedure FrameLimiterStart(out StartTick: QWord);
begin
  StartTick := GetTickCount64;
end;

procedure FrameLimiterEnd(StartTick: QWord);
var
  frameEnd: QWord;
  elapsed: QWord;
begin
  if FrameCapMs = 0 then
    Exit;
  frameEnd := GetTickCount64;
  elapsed := frameEnd - StartTick;
  if elapsed < FrameCapMs then
    Delay(LongWord(FrameCapMs - elapsed));
end;

initialization
  SetFrameCapFps(50);
end.
