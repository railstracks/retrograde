unit EngSound;

{$MODE OBJFPC}
{$H+}

interface

uses
  EngSndTy;

type
  TSoundMode = EngSndTy.TSoundMode;
  TSound = EngSndTy.TSound;

procedure SoundSetMode(Mode: TSoundMode);
function SoundGetMode: TSoundMode;
procedure SoundInit;
procedure SoundShutdown;
procedure SoundUpdate;
function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
function SoundLoadPcs(const Path: String; out Sound: TSound): Boolean;
procedure SoundPlay(Sound: TSound);

implementation

uses
  EngLog
{$IFDEF USE_SDL}
  , EngSndSD
{$ENDIF}
{$IFDEF GO32V2}
  , EngSndS8
  , EngSnd16
  , EngSndPC
{$ENDIF}
  ;

var
  SoundModeRequested : TSoundMode = smNone;
  SoundModeActive : TSoundMode = smNone;
  SoundReady : Boolean = False;

procedure SoundSetMode(Mode: TSoundMode);
begin
  SoundModeRequested := Mode;
end;

function SoundGetMode: TSoundMode;
begin
  Result := SoundModeActive;
end;

procedure SoundInit;
{$IFDEF GO32V2}
var
  mode : TSoundMode;
{$ENDIF}
begin
  if SoundReady then
    Exit;

  if SoundModeRequested = smNone then
  begin
    SoundModeActive := smNone;
    SoundReady := True;
    LogMsg('Sound.Init: disabled');
    Exit;
  end;

{$IFDEF USE_SDL}
  if SoundModeRequested = smPCSpeaker then
  begin
    SoundModeActive := smPCSpeaker;
    SoundReady := True;
    LogMsg('Sound.Init: PC speaker mode (stub)');
    Exit;
  end;

  EngSndSD.SoundInit;
  SoundReady := EngSndSD.SoundIsReady;
  if SoundReady then
    SoundModeActive := smAuto
  else
    SoundModeActive := smAuto;
  Exit;
{$ENDIF}

{$IFDEF GO32V2}
  mode := SoundModeRequested;
  case mode of
    smNone:
      begin
        SoundModeActive := smNone;
        SoundReady := True;
      end;
    smSB16:
      begin
        EngSnd16.SoundInit;
        SoundReady := EngSnd16.SoundIsReady;
        if SoundReady then
          SoundModeActive := EngSnd16.SoundGetMode;
      end;
    smSB8:
      begin
        EngSndS8.SoundInit;
        SoundReady := EngSndS8.SoundIsReady;
        if SoundReady then
          SoundModeActive := EngSndS8.SoundGetMode;
      end;
    smPCSpeaker:
      begin
        EngSndPC.SoundInit;
        SoundReady := EngSndPC.SoundIsReady;
        if SoundReady then
          SoundModeActive := smPCSpeaker;
      end;
    smAuto:
      begin
        EngSnd16.SoundInit;
        SoundReady := EngSnd16.SoundIsReady;
        if SoundReady then
        begin
          SoundModeActive := EngSnd16.SoundGetMode;
          Exit;
        end;

        EngSndS8.SoundInit;
        SoundReady := EngSndS8.SoundIsReady;
        if SoundReady then
        begin
          SoundModeActive := EngSndS8.SoundGetMode;
          Exit;
        end;

        EngSndPC.SoundInit;
        SoundReady := EngSndPC.SoundIsReady;
        if SoundReady then
          SoundModeActive := smPCSpeaker;
      end;
  end;
{$ENDIF}
end;

procedure SoundShutdown;
begin
  if not SoundReady then
    Exit;

{$IFDEF USE_SDL}
  if SoundModeActive <> smNone then
    EngSndSD.SoundShutdown;
  SoundReady := False;
  SoundModeActive := smNone;
  Exit;
{$ENDIF}

{$IFDEF GO32V2}
  case SoundModeActive of
    smNone: ;
    smSB16: EngSnd16.SoundShutdown;
    smSB8: EngSndS8.SoundShutdown;
    smPCSpeaker: EngSndPC.SoundShutdown;
  else
    EngSndPC.SoundShutdown;
  end;
  SoundReady := False;
  SoundModeActive := smNone;
{$ENDIF}
end;

procedure SoundUpdate;
begin
  if not SoundReady then
    Exit;
  if SoundModeActive = smNone then
    Exit;

{$IFDEF USE_SDL}
  EngSndSD.SoundUpdate;
  Exit;
{$ENDIF}

{$IFDEF GO32V2}
  case SoundModeActive of
    smSB16: EngSnd16.SoundUpdate;
    smSB8: EngSndS8.SoundUpdate;
    smPCSpeaker: EngSndPC.SoundUpdate;
  else
    EngSndPC.SoundUpdate;
  end;
{$ENDIF}
end;

function SoundLoadWav(const Path: String; out Sound: TSound): Boolean;
begin
  Sound := nil;
  if not SoundReady then
  begin
    LogMsg('Sound.Load: not ready');
    Result := False;
    Exit;
  end;
  if SoundModeActive = smNone then
  begin
    Result := False;
    Exit;
  end;

{$IFDEF USE_SDL}
  Result := EngSndSD.SoundLoadWav(Path, Sound);
  Exit;
{$ENDIF}

{$IFDEF GO32V2}
  case SoundModeActive of
    smSB16: Result := EngSnd16.SoundLoadWav(Path, Sound);
    smSB8: Result := EngSndS8.SoundLoadWav(Path, Sound);
    smPCSpeaker: Result := EngSndPC.SoundLoadWav(Path, Sound);
  else
    Result := False;
  end;
{$ELSE}
  Result := False;
{$ENDIF}
end;

function SoundLoadPcs(const Path: String; out Sound: TSound): Boolean;
begin
  Sound := nil;
  if not SoundReady then
  begin
    LogMsg('Sound.Load: not ready');
    Result := False;
    Exit;
  end;
  if SoundModeActive = smNone then
  begin
    Result := False;
    Exit;
  end;

{$IFDEF USE_SDL}
  LogMsg('Sound.Load: PC speaker not supported');
  Result := False;
  Exit;
{$ENDIF}

{$IFDEF GO32V2}
  if SoundModeActive = smPCSpeaker then
    Result := EngSndPC.SoundLoadPcs(Path, Sound)
  else
    Result := False;
{$ELSE}
  Result := False;
{$ENDIF}
end;

procedure SoundPlay(Sound: TSound);
begin
  if not SoundReady then
    Exit;
  if SoundModeActive = smNone then
    Exit;

{$IFDEF USE_SDL}
  EngSndSD.SoundPlay(Sound);
  Exit;
{$ENDIF}

{$IFDEF GO32V2}
  case SoundModeActive of
    smSB16: EngSnd16.SoundPlay(Sound);
    smSB8: EngSndS8.SoundPlay(Sound);
    smPCSpeaker: EngSndPC.SoundPlay(Sound);
  else
    EngSndPC.SoundPlay(Sound);
  end;
{$ENDIF}
end;

end.
