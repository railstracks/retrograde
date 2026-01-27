unit EngMidiL;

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
  EngLog;

var
  MidiReady: Boolean = False;

procedure MidiInit;
begin
  MidiReady := False;
  LogMsg('MIDI.Init: not supported on this platform');
end;

procedure MidiShutdown;
begin
  MidiReady := False;
end;

procedure MidiUpdate;
begin
end;

function MidiLoad(const Path: String; out Song: TMidiSong): Boolean;
begin
  Song := nil;
  LogMsg('MIDI.Load: not supported');
  Result := False;
end;

procedure MidiPlay(Song: TMidiSong);
begin
  { no-op }
end;

procedure MidiStop;
begin
end;

function MidiIsReady: Boolean;
begin
  Result := MidiReady;
end;

function MidiGetBackendName: String;
begin
  Result := 'none';
end;

end.
