unit EngMidi;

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

{$IFDEF GO32V2}
uses
  EngMidiD;
{$ELSE}
uses
  EngMidiL;
{$ENDIF}

procedure MidiInit;
begin
  {$IFDEF GO32V2}
  EngMidiD.MidiInit;
  {$ELSE}
  EngMidiL.MidiInit;
  {$ENDIF}
end;

procedure MidiShutdown;
begin
  {$IFDEF GO32V2}
  EngMidiD.MidiShutdown;
  {$ELSE}
  EngMidiL.MidiShutdown;
  {$ENDIF}
end;

procedure MidiUpdate;
begin
  {$IFDEF GO32V2}
  EngMidiD.MidiUpdate;
  {$ELSE}
  EngMidiL.MidiUpdate;
  {$ENDIF}
end;

function MidiLoad(const Path: String; out Song: TMidiSong): Boolean;
begin
  {$IFDEF GO32V2}
  Result := EngMidiD.MidiLoad(Path, Song);
  {$ELSE}
  Result := EngMidiL.MidiLoad(Path, Song);
  {$ENDIF}
end;

procedure MidiPlay(Song: TMidiSong);
begin
  {$IFDEF GO32V2}
  EngMidiD.MidiPlay(Song);
  {$ELSE}
  EngMidiL.MidiPlay(Song);
  {$ENDIF}
end;

procedure MidiStop;
begin
  {$IFDEF GO32V2}
  EngMidiD.MidiStop;
  {$ELSE}
  EngMidiL.MidiStop;
  {$ENDIF}
end;

function MidiIsReady: Boolean;
begin
  {$IFDEF GO32V2}
  Result := EngMidiD.MidiIsReady;
  {$ELSE}
  Result := EngMidiL.MidiIsReady;
  {$ENDIF}
end;

function MidiGetBackendName: String;
begin
  {$IFDEF GO32V2}
  Result := EngMidiD.MidiGetBackendName;
  {$ELSE}
  Result := EngMidiL.MidiGetBackendName;
  {$ENDIF}
end;

end.
