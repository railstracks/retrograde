unit EngSndTy;

{$MODE OBJFPC}
{$H+}

interface

{$IFDEF USE_SDL}
uses
  sdl2;
{$ENDIF}

type
  TSoundMode = (
    smNone,
    smAuto,
    smSB8,
    smSB16,
    smPCSpeaker
  );

  TSound = class
  public
{$IFDEF USE_SDL}
    FDevice : TSDL_AudioDeviceID;
    FSpec   : TSDL_AudioSpec;
    FBuffer : PUInt8;
    FLength : UInt32;
{$ENDIF}
{$IFDEF GO32V2}
    FData   : PByte;
    FLength : LongInt;
    FDataBytes : LongInt;
    FSampleBits : Byte;
{$ENDIF}
    constructor Create;
    destructor Destroy; override;
  end;

implementation

constructor TSound.Create;
begin
  inherited Create;
{$IFDEF USE_SDL}
  FDevice := 0;
  FillChar(FSpec, SizeOf(FSpec), 0);
  FBuffer := nil;
  FLength := 0;
{$ENDIF}
{$IFDEF GO32V2}
  FData := nil;
  FLength := 0;
  FDataBytes := 0;
  FSampleBits := 0;
{$ENDIF}
end;

destructor TSound.Destroy;
begin
{$IFDEF USE_SDL}
  if FDevice <> 0 then
  begin
    SDL_CloseAudioDevice(FDevice);
    FDevice := 0;
  end;
  if FBuffer <> nil then
  begin
    SDL_FreeWAV(FBuffer);
    FBuffer := nil;
    FLength := 0;
  end;
{$ENDIF}
{$IFDEF GO32V2}
  if FData <> nil then
  begin
    FreeMem(FData);
    FData := nil;
    FLength := 0;
    FDataBytes := 0;
    FSampleBits := 0;
  end;
{$ENDIF}
  inherited Destroy;
end;

end.
