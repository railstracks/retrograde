unit AppFrame;

{$MODE OBJFPC}

interface

procedure SetFrameCapFps(Fps: Integer);
procedure FrameLimiterStart(out StartTick: QWord);
procedure FrameLimiterEnd(StartTick: QWord);

implementation

uses
  Crt,
  SysUtils
  {$IFDEF GO32V2}
  , Dos,
  Go32
  {$ENDIF}
  ;

var
  FrameCapUs: QWord;

function GetFrameTimeUs: QWord;
{$IFDEF GO32V2}
const
  PIT_FREQ = 1193182; { Hz }
  BIOS_TICK_US = 54925; { 65536 / PIT_FREQ * 1e6 }
var
  ticks1 : LongWord;
  ticks2 : LongWord;
  pit    : Word;
  sub    : LongWord;

  function ReadBiosTicks: LongWord;
  begin
    dosmemget($40, $6C, Result, SizeOf(Result));
  end;

  function ReadPitCounter: Word;
  var
    lo, hi: Byte;
  begin
    Port[$43] := $00; { latch channel 0 }
    lo := Port[$40];
    hi := Port[$40];
    Result := Word(lo) or (Word(hi) shl 8);
  end;
begin
  repeat
    ticks1 := ReadBiosTicks;
    pit := ReadPitCounter;
    ticks2 := ReadBiosTicks;
  until ticks1 = ticks2;

  sub := 65536 - pit;
  Result := QWord(ticks1) * BIOS_TICK_US +
    (QWord(sub) * 1000000) div PIT_FREQ;
end;
{$ELSE}
begin
  Result := QWord(GetTickCount64) * 1000;
end;
{$ENDIF}

procedure SetFrameCapFps(Fps: Integer);
begin
  if Fps <= 0 then
    FrameCapUs := 0
  else
    FrameCapUs := 1000000 div QWord(Fps);
end;

procedure FrameLimiterStart(out StartTick: QWord);
begin
  StartTick := GetFrameTimeUs;
end;

procedure FrameLimiterEnd(StartTick: QWord);
var
  frameEnd: QWord;
  target : QWord;
  remaining: QWord;
  sleepMs: LongWord;
begin
  if FrameCapUs = 0 then
    Exit;
  frameEnd := GetFrameTimeUs;
  target := StartTick + FrameCapUs;
  if frameEnd >= target then
    Exit;
  remaining := target - frameEnd;
{$IFNDEF GO32V2}
  if remaining > 2000 then
  begin
    sleepMs := LongWord(remaining div 1000);
    if sleepMs > 0 then
      Delay(sleepMs);
  end;
{$ENDIF}
  repeat
    frameEnd := GetFrameTimeUs;
  until frameEnd >= target;
end;

initialization
  SetFrameCapFps(50);
end.
