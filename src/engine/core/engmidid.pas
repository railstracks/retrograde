unit EngMidiD;

{$MODE OBJFPC}
{$H+}

interface

uses
  EngMidTy;

procedure MidiInit;
procedure MidiShutdown;
procedure MidiUpdate;
function MidiLoad(const Path: String; out Song: TMidiSong): Boolean;
procedure MidiPlay(Song: TMidiSong);
procedure MidiStop;
function MidiIsReady: Boolean;
function MidiGetBackendName: String;

implementation

uses
  Classes,
  SysUtils,
  EngLog,
  Dos,
  Go32;

const
  MPU_BASE = $330;
  MPU_DATA = MPU_BASE;
  MPU_STAT = MPU_BASE + 1;
  MPU_CMD  = MPU_BASE + 1;

  PIT_FREQ = 1193180; { Hz }
  BIOS_TICK_US = 54925; { 65536 / PIT_FREQ * 1e6 }

type
  TMidiEvent = record
    Tick     : LongInt;
    Status   : Byte;
    Data1    : Byte;
    Data2    : Byte;
    DataLen  : Byte;
    IsTempo  : Boolean;
    TempoUs  : LongInt;
  end;

var
  MidiReady    : Boolean = False;
  MidiPlaying  : Boolean = False;
  CurrentSong  : TMidiSong = nil;
  CurrentIndex : Integer = 0;
  StartUs      : QWord = 0;

function GetTimeUs: QWord;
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

function MpuWaitReady: Boolean;
var
  i: Integer;
begin
  for i := 0 to 65535 do
  begin
    if (Port[MPU_STAT] and $40) = 0 then
      Exit(True);
  end;
  Result := False;
end;

function MpuWriteCmd(Cmd: Byte): Boolean;
begin
  if not MpuWaitReady then
    Exit(False);
  Port[MPU_CMD] := Cmd;
  Result := True;
end;

function MpuWriteData(Data: Byte): Boolean;
begin
  if not MpuWaitReady then
    Exit(False);
  Port[MPU_DATA] := Data;
  Result := True;
end;

function MpuReadData(out Data: Byte): Boolean;
var
  i: Integer;
begin
  for i := 0 to 65535 do
  begin
    { Bit 7 (DSR) is active low: 0 means a byte is waiting at MPU_DATA. }
    if (Port[MPU_STAT] and $80) = 0 then
    begin
      Data := Port[MPU_DATA];
      Exit(True);
    end;
  end;
  Result := False;
end;

function MidiDataLen(Status: Byte): Byte;
begin
  case Status and $F0 of
    $C0, $D0: Result := 1;
    $80, $90, $A0, $B0, $E0: Result := 2;
  else
    Result := 0;
  end;
end;

function ReadVarLen(const Bytes: PByte; var Index: LongInt; Max: LongInt): LongInt;
var
  b: Byte;
  value: LongInt;
begin
  value := 0;
  while Index < Max do
  begin
    b := Bytes[Index];
    Inc(Index);
    value := (value shl 7) or (b and $7F);
    if (b and $80) = 0 then
      Break;
  end;
  Result := value;
end;

procedure SortEvents(var Events: array of TMidiEvent; L, R: Integer);
var
  i, j: Integer;
  pivot: TMidiEvent;
  tmp: TMidiEvent;
begin
  i := L;
  j := R;
  pivot := Events[(L + R) shr 1];
  repeat
    while (Events[i].Tick < pivot.Tick) or
      ((Events[i].Tick = pivot.Tick) and Events[i].IsTempo and not pivot.IsTempo) do
      Inc(i);
    while (Events[j].Tick > pivot.Tick) or
      ((Events[j].Tick = pivot.Tick) and not Events[j].IsTempo and pivot.IsTempo) do
      Dec(j);
    if i <= j then
    begin
      tmp := Events[i];
      Events[i] := Events[j];
      Events[j] := tmp;
      Inc(i);
      Dec(j);
    end;
  until i > j;
  if L < j then SortEvents(Events, L, j);
  if i < R then SortEvents(Events, i, R);
end;

function MidiLoad(const Path: String; out Song: TMidiSong): Boolean;
var
  fs: TFileStream;
  data: PByte;
  size: LongInt;
  idx: LongInt;
  hdr: array[0..3] of Char;
  format, tracks: Word;
  division: Word;
  trackLen: LongInt;
  trackEnd: LongInt;
  evtCount: Integer;
  events: array of TMidiEvent;
  tempEvents: array of TMidiEvent;
  tempCount: Integer;
  tick: LongInt;
  delta: LongInt;
  b: Byte;
  status: Byte;
  data1: Byte;
  data2: Byte;
  len: LongInt;
  metaType: Byte;
  tempo: LongInt;
  tempoUs: LongInt;
  i: Integer;
  outEvents: PMidiOutEvent;
  outCount: Integer;
  curTick: LongInt;
  curTime: QWord;
  curTempo: LongInt;
  deltaTicks: LongInt;
  ppqn: LongInt;
begin
  Song := nil;
  if not FileExists(Path) then
  begin
    LogMsg('MIDI.Load: missing ' + Path);
    Exit(False);
  end;

  fs := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
  try
    size := fs.Size;
    if size < 14 then
      Exit(False);
    GetMem(data, size);
    try
      if fs.Read(data^, size) <> size then
        Exit(False);
      idx := 0;
      Move(data^, hdr, 4);
      if (hdr[0] <> 'M') or (hdr[1] <> 'T') or (hdr[2] <> 'h') or (hdr[3] <> 'd') then
        Exit(False);
      idx := 4;
      idx := idx + 4; { header length }
      format := (data[idx] shl 8) or data[idx + 1];
      idx := idx + 2;
      tracks := (data[idx] shl 8) or data[idx + 1];
      idx := idx + 2;
      division := (data[idx] shl 8) or data[idx + 1];
      idx := idx + 2;
      ppqn := division;
      if ppqn = 0 then
        Exit(False);

      tempCount := 0;
      SetLength(events, 0);
      for i := 0 to tracks - 1 do
      begin
        if idx + 8 > size then
          Break;
        Move(PByte(PtrUInt(data) + PtrUInt(idx))^, hdr, 4);
        if (hdr[0] <> 'M') or (hdr[1] <> 'T') or (hdr[2] <> 'r') or (hdr[3] <> 'k') then
          Break;
        idx := idx + 4;
        trackLen := (data[idx] shl 24) or (data[idx + 1] shl 16) or
          (data[idx + 2] shl 8) or data[idx + 3];
        idx := idx + 4;
        trackEnd := idx + trackLen;
        if trackEnd > size then
          Break;

        tick := 0;
        status := 0;
        while idx < trackEnd do
        begin
          delta := ReadVarLen(data, idx, trackEnd);
          tick := tick + delta;
          if idx >= trackEnd then
            Break;
          b := data[idx];
          Inc(idx);

          if b = $FF then
          begin
            if idx >= trackEnd then Break;
            metaType := data[idx];
            Inc(idx);
            len := ReadVarLen(data, idx, trackEnd);
            if (metaType = $51) and (len = 3) and (idx + 2 < trackEnd) then
            begin
              tempo := (data[idx] shl 16) or (data[idx + 1] shl 8) or data[idx + 2];
              tempoUs := tempo;
              SetLength(events, tempCount + 1);
              events[tempCount].Tick := tick;
              events[tempCount].IsTempo := True;
              events[tempCount].TempoUs := tempoUs;
              Inc(tempCount);
            end;
            idx := idx + len;
            Continue;
          end;

          if (b = $F0) or (b = $F7) then
          begin
            len := ReadVarLen(data, idx, trackEnd);
            idx := idx + len;
            Continue;
          end;

          if b < $80 then
          begin
            if status = 0 then
              Continue;
            data1 := b;
          end
          else
          begin
            status := b;
            if (status >= $F0) then
            begin
              Continue;
            end;
            if idx >= trackEnd then Break;
            data1 := data[idx];
            Inc(idx);
          end;

          len := MidiDataLen(status);
          if len = 0 then
            Continue;

          data2 := 0;
          if len = 2 then
          begin
            if idx >= trackEnd then Break;
            data2 := data[idx];
            Inc(idx);
          end;

          SetLength(events, tempCount + 1);
          events[tempCount].Tick := tick;
          events[tempCount].Status := status;
          events[tempCount].Data1 := data1;
          events[tempCount].Data2 := data2;
          events[tempCount].DataLen := len;
          events[tempCount].IsTempo := False;
          Inc(tempCount);
        end;
        idx := trackEnd;
      end;

      if tempCount = 0 then
        Exit(False);

      SetLength(tempEvents, tempCount);
      for i := 0 to tempCount - 1 do
        tempEvents[i] := events[i];

      SortEvents(tempEvents, 0, tempCount - 1);

      outCount := 0;
      outEvents := nil;
      curTick := 0;
      curTime := 0;
      curTempo := 500000;

      for i := 0 to tempCount - 1 do
      begin
        deltaTicks := tempEvents[i].Tick - curTick;
        if deltaTicks < 0 then
          deltaTicks := 0;
        if deltaTicks <> 0 then
          curTime := curTime + (QWord(deltaTicks) * QWord(curTempo)) div QWord(ppqn);
        curTick := tempEvents[i].Tick;

        if tempEvents[i].IsTempo then
        begin
          if tempEvents[i].TempoUs > 0 then
            curTempo := tempEvents[i].TempoUs;
          Continue;
        end;

        Inc(outCount);
        ReAllocMem(outEvents, outCount * SizeOf(TMidiOutEvent));
        outEvents[outCount - 1].TimeUs := curTime;
        outEvents[outCount - 1].Status := tempEvents[i].Status;
        outEvents[outCount - 1].Data1 := tempEvents[i].Data1;
        outEvents[outCount - 1].Data2 := tempEvents[i].Data2;
        outEvents[outCount - 1].DataLen := tempEvents[i].DataLen;
      end;

      Song := TMidiSong.Create;
      Song.FEvents := outEvents;
      Song.FEventCount := outCount;
      Song.FDataBytes := outCount * SizeOf(TMidiOutEvent);
      LogMsg('MIDI.Load: ok events=' + IntToStr(outCount));
      Result := True;
    finally
      FreeMem(data);
    end;
  finally
    fs.Free;
  end;
end;

procedure MidiInit;
var
  resp: Byte;
begin
  MidiReady := False;
  MidiPlaying := False;
  CurrentSong := nil;
  CurrentIndex := 0;
  StartUs := 0;

  LogMsg('MIDI.Init: MPU-401');
  if not MpuWriteCmd($FF) then
  begin
    LogMsg('MIDI.Init: reset command failed');
    Exit;
  end;
  if not MpuReadData(resp) or (resp <> $FE) then
  begin
    { No ACK. An MPU-401 already in UART mode only leaves it on FFh and
      does not acknowledge, so reset once more; an interface that never
      acknowledges (UART-only clones, DOSBox's mpu401=uart) is still
      taken into UART mode below. }
    LogMsg('MIDI.Init: no ACK, resetting again');
    if not MpuWriteCmd($FF) then
    begin
      LogMsg('MIDI.Init: reset command failed');
      Exit;
    end;
    if not MpuReadData(resp) or (resp <> $FE) then
    begin
      { Go on only if the status port still looks like an idle MPU-401:
        ready to receive (bit 6 = 0) and no byte waiting (bit 7 = 1). }
      if (Port[MPU_STAT] and $C0) <> $80 then
      begin
        LogMsg('MIDI.Init: no ACK');
        Exit;
      end;
      LogMsg('MIDI.Init: no ACK, assuming a UART-only interface');
    end;
  end;
  if not MpuWriteCmd($3F) then
  begin
    LogMsg('MIDI.Init: UART mode failed');
    Exit;
  end;

  MidiReady := True;
  LogMsg('MIDI.Init: ready');
end;

procedure MidiShutdown;
begin
  MidiPlaying := False;
  CurrentSong := nil;
  CurrentIndex := 0;
  StartUs := 0;
  MidiReady := False;
end;

procedure MidiUpdate;
var
  nowUs: QWord;
  evt: TMidiOutEvent;
begin
  if not (MidiReady and MidiPlaying) then
    Exit;
  if (CurrentSong = nil) or (CurrentSong.FEvents = nil) or
     (CurrentSong.FEventCount <= 0) then
  begin
    MidiPlaying := False;
    Exit;
  end;

  nowUs := GetTimeUs - StartUs;
  while CurrentIndex < CurrentSong.FEventCount do
  begin
    evt := CurrentSong.FEvents[CurrentIndex];
    if evt.TimeUs > nowUs then
      Break;

    if evt.DataLen >= 1 then
      MpuWriteData(evt.Status);
    if evt.DataLen >= 1 then
      MpuWriteData(evt.Data1);
    if evt.DataLen >= 2 then
      MpuWriteData(evt.Data2);

    Inc(CurrentIndex);
  end;

  if CurrentIndex >= CurrentSong.FEventCount then
    MidiPlaying := False;
end;

procedure MidiPlay(Song: TMidiSong);
begin
  if not MidiReady then
    Exit;
  if (Song = nil) or (Song.FEvents = nil) or (Song.FEventCount <= 0) then
    Exit;
  CurrentSong := Song;
  CurrentIndex := 0;
  StartUs := GetTimeUs;
  MidiPlaying := True;
end;

procedure MidiStop;
begin
  MidiPlaying := False;
end;

function MidiIsReady: Boolean;
begin
  Result := MidiReady;
end;

function MidiGetBackendName: String;
begin
  if MidiReady then
    Result := 'mpu401'
  else
    Result := 'none';
end;

end.
