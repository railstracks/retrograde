unit BackSDL;

{$MODE OBJFPC}

interface

uses
  Render,
  Surf2D,
  EngState
{$IFDEF USE_SDL}
  , Palette
  , sdl2
{$ENDIF}
  ;

type
  TSDLBackend = class(TInterfacedObject, IRenderBackend)
  private
    FSurface : TSurf2D;
{$IFDEF USE_SDL}
    FWindow   : PSDL_Window;
    FRenderer : PSDL_Renderer;
    FTexture  : PSDL_Texture;
    FFrameBuf : PCardinal;
    FPalette  : TVgaPalette32;
    FWidth    : Integer;
    FHeight   : Integer;
    FActive   : Boolean;
{$ENDIF}
  public
    constructor Create(ASurface: TSurf2D);

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

implementation

uses
  SysUtils,
  EngLog,
  SdlCore;

constructor TSDLBackend.Create(ASurface: TSurf2D);
begin
  inherited Create;
  FSurface := ASurface;
{$IFDEF USE_SDL}
  FWindow := nil;
  FRenderer := nil;
  FTexture := nil;
  FFrameBuf := nil;
  FActive := False;
{$ENDIF}
end;

procedure TSDLBackend.Init(const Desc: TSurfaceDesc);
begin
{$IFDEF USE_SDL}
  if FActive then
    Exit;

  if not SdlAcquire then
  begin
    LogMsg('SDL.Init: failed to initialize SDL: ' + StrPas(SDL_GetError));
    Exit;
  end;

  FWidth := Desc.Width;
  FHeight := Desc.Height;
  if (FWidth <= 0) or (FHeight <= 0) then
  begin
    LogMsg('SDL.Init: invalid surface size');
    SdlRelease;
    Exit;
  end;

  SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, '0');

  FWindow := SDL_CreateWindow(
    'Retrograde',
    SDL_WINDOWPOS_CENTERED,
    SDL_WINDOWPOS_CENTERED,
    FWidth,
    FHeight,
    SDL_WINDOW_SHOWN
  );
  if FWindow = nil then
  begin
    LogMsg('SDL.Init: window creation failed: ' + StrPas(SDL_GetError));
    SdlRelease;
    Exit;
  end;

  FRenderer := SDL_CreateRenderer(FWindow, -1, SDL_RENDERER_SOFTWARE);
  if FRenderer = nil then
    FRenderer := SDL_CreateRenderer(FWindow, -1, SDL_RENDERER_ACCELERATED);
  if FRenderer = nil then
    FRenderer := SDL_CreateRenderer(
      FWindow,
      -1,
      SDL_RENDERER_ACCELERATED or SDL_RENDERER_PRESENTVSYNC
    );

  if FRenderer = nil then
  begin
    LogMsg('SDL.Init: renderer creation failed: ' + StrPas(SDL_GetError));
    SDL_DestroyWindow(FWindow);
    FWindow := nil;
    SdlRelease;
    Exit;
  end;

  FTexture := SDL_CreateTexture(
    FRenderer,
    SDL_PIXELFORMAT_ARGB8888,
    SDL_TEXTUREACCESS_STREAMING,
    FWidth,
    FHeight
  );
  if FTexture = nil then
  begin
    LogMsg('SDL.Init: texture creation failed: ' + StrPas(SDL_GetError));
    SDL_DestroyRenderer(FRenderer);
    SDL_DestroyWindow(FWindow);
    FRenderer := nil;
    FWindow := nil;
    SdlRelease;
    Exit;
  end;

  GetMem(FFrameBuf, FWidth * FHeight * SizeOf(Cardinal));
  FillChar(FFrameBuf^, FWidth * FHeight * SizeOf(Cardinal), 0);
  BuildVgaPalette32(FPalette);

  FActive := True;
  StateSetString('SVGA_ACTIVE', '0');
  StateSetString('VIDEOMODE', IntToStr(FWidth) + 'x' +
    IntToStr(FHeight) + 'x8');
  StateSetString('VIDEOMODE_W', IntToStr(FWidth));
  StateSetString('VIDEOMODE_H', IntToStr(FHeight));
  StateSetString('VIDEOMODE_BPP', '8');
{$ELSE}
  { SDL backend stub }
  StateSetString('SVGA_ACTIVE', '0');
  StateSetString('VIDEOMODE', 'SDL-stub');
  StateSetString('VIDEOMODE_W', IntToStr(Desc.Width));
  StateSetString('VIDEOMODE_H', IntToStr(Desc.Height));
  StateSetString('VIDEOMODE_BPP', '8');
{$ENDIF}
end;

procedure TSDLBackend.Present;
{$IFDEF USE_SDL}
var
  i     : Integer;
  total : Integer;
{$ENDIF}
begin
{$IFDEF USE_SDL}
  if not FActive then
    Exit;

  if (FFrameBuf = nil) or (FSurface = nil) then
    Exit;

  { Convert 8-bit surface to ARGB8888 }
  total := FWidth * FHeight;
  for i := 0 to total - 1 do
    FFrameBuf[i] := FPalette[FSurface.Pixels[i]];

  SDL_UpdateTexture(FTexture, nil, FFrameBuf, FWidth * SizeOf(Cardinal));
  SDL_RenderClear(FRenderer);
  SDL_RenderCopy(FRenderer, FTexture, nil, nil);
  SDL_RenderPresent(FRenderer);
{$ELSE}
  { SDL backend stub }
{$ENDIF}
end;

procedure TSDLBackend.Shutdown;
begin
{$IFDEF USE_SDL}
  if not FActive then
    Exit;

  if FFrameBuf <> nil then
  begin
    FreeMem(FFrameBuf);
    FFrameBuf := nil;
  end;

  if FTexture <> nil then
  begin
    SDL_DestroyTexture(FTexture);
    FTexture := nil;
  end;

  if FRenderer <> nil then
  begin
    SDL_DestroyRenderer(FRenderer);
    FRenderer := nil;
  end;

  if FWindow <> nil then
  begin
    SDL_DestroyWindow(FWindow);
    FWindow := nil;
  end;

  FActive := False;
  SdlRelease;
{$ELSE}
  { SDL backend stub }
{$ENDIF}
end;

end.
