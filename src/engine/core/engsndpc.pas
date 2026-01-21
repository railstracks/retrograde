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
procedure SoundPlay(Sound: TSound);
function SoundIsReady: Boolean;
function SoundGetMode: TSoundMode;

implementation

uses
  EngLog;

var
  SoundReady : Boolean = False;

procedure SoundInit;
begin
  SoundReady := True;
  LogMsg('Sound.Init: PC speaker mode (stub)');
end;

procedure SoundShutdown;
begin
  SoundReady := False;
  LogMsg('Sound.Shutdown: PC speaker mode');
end;

procedure SoundUpdate;
begin
end;

function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
begin
  Sound := nil;
  LogMsg('Sound.Load: PC speaker not supported');
  Result := False;
end;

procedure SoundPlay(Sound: TSound);
begin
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
