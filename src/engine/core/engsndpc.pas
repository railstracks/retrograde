unit EngSndPC;

{$MODE OBJFPC}
{$H+}

interface

uses
  EngSndTy;

procedure SoundInit;
procedure SoundShutdown;
procedure SoundUpdate;
function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
function SoundLoadPcs(const Path: String; out Sound: TSound): Boolean;
procedure SoundPlay(Sound: TSound);
function SoundIsReady: Boolean;
function SoundGetMode: TSoundMode;

implementation

uses
  Classes,
  SysUtils,
  EngLog
  {$IFDEF GO32V2}
  , Dos,
  Go32
  {$ENDIF}
  ;

var
  SoundReady : Boolean = False;
  SoundPlaying : Boolean = False;
  CurrentSound : TSound = nil;
  CurrentIndex : Integer = 0;
  CurrentEndUs : QWord = 0;

const
  PIT_FREQ = 1193180; { Hz }
  BIOS_TICK_US = 54925; { 65536 / PIT_FREQ * 1e6 }

const
  PCS_MAGIC_0 = 'P';
  PCS_MAGIC_1 = 'C';
  PCS_MAGIC_2 = 'S';
  PCS_MAGIC_3 = '1';

  PCS_KIND_TONE    = 0;
  PCS_KIND_SILENCE = 1;

type
  TPCSHeader = packed record
    Magic : array[0..3] of Char;
    EventCount : Word;
    Flags : Word;
    DefaultVolume : Word;
    Reserved : array[0..5] of Byte;
  end;

  TPCSEvent = packed record
    Kind : Byte;
    Flags : Byte;
    FreqHz : Word;
    DurationMs : Word;
  end;

  PPCSEvent = ^TPCSEvent;

function GetTimeUs: QWord;
{$IFDEF GO32V2}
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
  Result := 0;
end;
{$ENDIF}

procedure SpeakerOff;
{$IFDEF GO32V2}
var
  v : Byte;
begin
  v := Port[$61];
  v := v and $FC;
  Port[$61] := v;
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure SpeakerTone(FreqHz: Word);
{$IFDEF GO32V2}
var
  divisor : Word;
  v : Byte;
begin
  if FreqHz = 0 then
  begin
    SpeakerOff;
    Exit;
  end;
  divisor := Word(PIT_FREQ div FreqHz);
  if divisor = 0 then
    divisor := 1;

  Port[$43] := $B6; { channel 2, lobyte/hibyte, mode 3 }
  Port[$42] := Byte(divisor and $FF);
  Port[$42] := Byte((divisor shr 8) and $FF);

  v := Port[$61];
  v := v or $03;
  Port[$61] := v;
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure StartEvent(const Events: PPCSEvent; Index: Integer; StartUs: QWord);
var
  evt : TPCSEvent;
begin
  evt := Events[Index];
  if (evt.Kind = PCS_KIND_TONE) and (evt.FreqHz <> 0) then
    SpeakerTone(evt.FreqHz)
  else
    SpeakerOff;

  if evt.DurationMs = 0 then
    CurrentEndUs := StartUs
  else
    CurrentEndUs := StartUs + QWord(evt.DurationMs) * 1000;
end;

procedure SoundInit;
begin
  SoundReady := True;
  SoundPlaying := False;
  CurrentSound := nil;
  CurrentIndex := 0;
  CurrentEndUs := 0;
  LogMsg('Sound.Init: PC speaker mode');
end;

procedure SoundShutdown;
begin
  SpeakerOff;
  SoundReady := False;
  SoundPlaying := False;
  CurrentSound := nil;
  CurrentIndex := 0;
  CurrentEndUs := 0;
  LogMsg('Sound.Shutdown: PC speaker mode');
end;

procedure SoundUpdate;
var
  nowUs : QWord;
  events : PPCSEvent;
begin
  if not (SoundReady and SoundPlaying) then
    Exit;
  if (CurrentSound = nil) or (CurrentSound.FData = nil) or
     (CurrentSound.FLength <= 0) then
  begin
    SoundPlaying := False;
    SpeakerOff;
    Exit;
  end;

  nowUs := GetTimeUs;
  events := PPCSEvent(CurrentSound.FData);
  while SoundPlaying do
  begin
    if nowUs < CurrentEndUs then
      Break;
    Inc(CurrentIndex);
    if CurrentIndex >= CurrentSound.FLength then
    begin
      SoundPlaying := False;
      SpeakerOff;
      Exit;
    end;
    StartEvent(events, CurrentIndex, nowUs);
  end;
end;

function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
begin
  Sound := nil;
  LogMsg('Sound.Load: PC speaker not supported');
  Result := False;
end;

function SoundLoadPcs(const Path: String; out Sound: TSound): Boolean;
var
  header : TPCSHeader;
  data : PByte;
  dataBytes : LongInt;
  fs : TFileStream;
  readBytes : LongInt;
begin
  Sound := nil;
  if not SoundReady then
  begin
    LogMsg('Sound.Load: not ready');
    Result := False;
    Exit;
  end;
  if not FileExists(Path) then
  begin
    LogMsg('Sound.Load: missing ' + Path);
    Result := False;
    Exit;
  end;

  fs := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
  try
    if fs.Read(header, SizeOf(header)) <> SizeOf(header) then
    begin
      LogMsg('Sound.Load: bad header');
      Result := False;
      Exit;
    end;
    if (header.Magic[0] <> PCS_MAGIC_0) or
       (header.Magic[1] <> PCS_MAGIC_1) or
       (header.Magic[2] <> PCS_MAGIC_2) or
       (header.Magic[3] <> PCS_MAGIC_3) then
    begin
      LogMsg('Sound.Load: invalid magic');
      Result := False;
      Exit;
    end;
    if header.EventCount = 0 then
    begin
      LogMsg('Sound.Load: empty');
      Result := False;
      Exit;
    end;

    dataBytes := LongInt(header.EventCount) * SizeOf(TPCSEvent);
    if dataBytes > fs.Size - SizeOf(header) then
    begin
      LogMsg('Sound.Load: truncated');
      Result := False;
      Exit;
    end;

    GetMem(data, dataBytes);
    readBytes := fs.Read(data^, dataBytes);
    if readBytes <> dataBytes then
    begin
      FreeMem(data);
      LogMsg('Sound.Load: read failed');
      Result := False;
      Exit;
    end;

    Sound := TSound.Create;
    Sound.FData := data;
    Sound.FLength := header.EventCount;
    Sound.FDataBytes := dataBytes;
    Sound.FSampleBits := 0;

    LogMsg('Sound.Load: PCS ok events=' + IntToStr(Sound.FLength));
    Result := True;
  finally
    fs.Free;
  end;
end;

procedure SoundPlay(Sound: TSound);
var
  events : PPCSEvent;
  nowUs : QWord;
begin
  if (Sound = nil) or (Sound.FData = nil) or (Sound.FLength <= 0) then
    Exit;
  CurrentSound := Sound;
  CurrentIndex := 0;
  SoundPlaying := True;
  events := PPCSEvent(CurrentSound.FData);
  nowUs := GetTimeUs;
  StartEvent(events, CurrentIndex, nowUs);
end;

function SoundIsReady: Boolean;
begin
  Result := SoundReady;
end;

function SoundGetMode: TSoundMode;
begin
  Result := smPCSpeaker;
end;

end.
