unit EngSndSD;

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

implementation

uses
  SysUtils,
  EngLog,
  sdl2,
  SdlCore;

const
  SOUND_DEBUG_PLAY = False;

var
  SoundReady : Boolean = False;
  SoundAcquired : Boolean = False;
  AudioStarted : Boolean = False;

procedure SoundInit;
begin
  if SoundReady then
    Exit;

  LogMsg('Sound.Init: start');
  if not SdlAcquire then
  begin
    LogMsg('Sound.Init: SDL init failed: ' + StrPas(SDL_GetError));
    Exit;
  end;
  SoundAcquired := True;
  LogMsg('Sound.Init: SDL acquired');

  if SDL_WasInit(SDL_INIT_AUDIO) = 0 then
  begin
    if SDL_InitSubSystem(SDL_INIT_AUDIO) <> 0 then
    begin
      LogMsg('Sound.Init: audio init failed: ' + StrPas(SDL_GetError));
      SdlRelease;
      SoundAcquired := False;
      Exit;
    end;
    AudioStarted := True;
    LogMsg('Sound.Init: audio subsystem ready');
  end;

  SoundReady := True;
  LogMsg('Sound.Init: ready');
end;

function SoundIsReady: Boolean;
begin
  Result := SoundReady;
end;

procedure SoundShutdown;
begin
  LogMsg('Sound.Shutdown: start');
  SoundReady := False;
  if AudioStarted then
  begin
    SDL_QuitSubSystem(SDL_INIT_AUDIO);
    AudioStarted := False;
  end;
  if SoundAcquired then
  begin
    SdlRelease;
    SoundAcquired := False;
  end;
  LogMsg('Sound.Shutdown: done');
end;

procedure SoundUpdate;
begin
end;

function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
var
  wavSpec : TSDL_AudioSpec;
  wavBuf  : PUInt8;
  wavLen  : UInt32;
begin
  Sound := nil;
  Result := False;

  if not SoundReady then
  begin
    LogMsg('Sound.Load: not ready');
    Exit;
  end;

  wavBuf := nil;
  wavLen := 0;
  FillChar(wavSpec, SizeOf(wavSpec), 0);

  LogMsg('Sound.Load: ' + Path);
  if SDL_LoadWAV(PChar(AnsiString(Path)), @wavSpec, @wavBuf, @wavLen) = nil then
  begin
    LogMsg('Sound.Load: failed: ' + StrPas(SDL_GetError));
    Exit;
  end;

  Sound := TSound.Create;
  Sound.FSpec := wavSpec;
  Sound.FBuffer := wavBuf;
  Sound.FLength := wavLen;

  Sound.FDevice := SDL_OpenAudioDevice(nil, 0, @wavSpec, nil, 0);
  if Sound.FDevice = 0 then
  begin
    LogMsg('Sound.Load: open device failed: ' + StrPas(SDL_GetError));
    Sound.Free;
    Sound := nil;
    Exit;
  end;

  LogMsg('Sound.Load: ok len=' + IntToStr(wavLen) +
    ' freq=' + IntToStr(wavSpec.freq) +
    ' ch=' + IntToStr(wavSpec.channels));

  Result := True;
end;

procedure SoundPlay(Sound: TSound);
begin
  if (Sound = nil) or (Sound.FDevice = 0) then
  begin
    if SOUND_DEBUG_PLAY then
      LogMsg('Sound.Play: invalid sound');
    Exit;
  end;

  if SOUND_DEBUG_PLAY then
    LogMsg('Sound.Play: queue len=' + IntToStr(Sound.FLength));
  SDL_ClearQueuedAudio(Sound.FDevice);
  SDL_QueueAudio(Sound.FDevice, Sound.FBuffer, Sound.FLength);
  SDL_PauseAudioDevice(Sound.FDevice, 0);
end;

end.
