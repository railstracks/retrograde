unit SdlCore;

{$MODE OBJFPC}

interface

function SdlAcquire: Boolean;
procedure SdlRelease;
function SdlIsReady: Boolean;

implementation

{$IFDEF USE_SDL}
uses
  sdl2;
{$ENDIF}

{$IFDEF USE_SDL}
var
  SdlRefCount : Integer = 0;
  SdlReady    : Boolean = False;
{$ENDIF}

function SdlAcquire: Boolean;
begin
{$IFDEF USE_SDL}
  if SdlRefCount = 0 then
  begin
    if SDL_Init(SDL_INIT_VIDEO) <> 0 then
    begin
      SdlReady := False;
      Exit(False);
    end;
    SdlReady := True;
  end;

  Inc(SdlRefCount);
  Result := SdlReady;
{$ELSE}
  Result := False;
{$ENDIF}
end;

procedure SdlRelease;
begin
{$IFDEF USE_SDL}
  if SdlRefCount <= 0 then
    Exit;

  Dec(SdlRefCount);
  if (SdlRefCount = 0) and SdlReady then
  begin
    SDL_Quit;
    SdlReady := False;
  end;
{$ENDIF}
end;

function SdlIsReady: Boolean;
begin
{$IFDEF USE_SDL}
  Result := SdlReady;
{$ELSE}
  Result := False;
{$ENDIF}
end;

end.
