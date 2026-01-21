unit EngSnd16;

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
  EngSndSB;

procedure SoundInit;
begin
  EngSndSB.SoundSetMode(smSB16);
  EngSndSB.SoundInit;
end;

procedure SoundShutdown;
begin
  EngSndSB.SoundShutdown;
end;

procedure SoundUpdate;
begin
  EngSndSB.SoundUpdate;
end;

function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
begin
  Result := EngSndSB.SoundLoadWav(Path, Sound);
end;

procedure SoundPlay(Sound: TSound);
begin
  EngSndSB.SoundPlay(Sound);
end;

function SoundIsReady: Boolean;
begin
  Result := EngSndSB.SoundIsReady;
end;

function SoundGetMode: TSoundMode;
begin
  Result := EngSndSB.SoundGetMode;
end;

end.
