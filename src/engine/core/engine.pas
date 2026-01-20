unit Engine;

{$MODE OBJFPC}

interface

type
  TAppEntry = procedure;

procedure EngineRun(AppEntry: TAppEntry);

implementation

uses
  EngPlat,
  EngInp,
  EngLog,
  EngSound,
  EngState,
  ScrMgr,
  Render,
  RendCfg,

  { Text pipeline }
  SurfText,
  RendText,
  BackText,

  { 2D pipeline }
  Surf2D,
  Rend2D,
  BackVGA,
  BackSVGA,
  BackAuto,
  BackSDL;

procedure EngineRun(AppEntry: TAppEntry);
var
  { Text pipeline }
  TextSurface    : TTextSurface;
  TextRenderer   : ITextRender;
  TextBackend    : IRenderBackend;

  { 2D pipeline }
  Surf2DInst     : TSurf2D;
  Basic2DRender  : IBasic2DRender;
  Basic2DBackend : IRenderBackend;
  Basic2DDesc    : TSurfaceDesc;

{$IFDEF GO32V2}
  VGABackend     : IRenderBackend;
  SVGABackend    : IRenderBackend;
{$ELSE}
  SDLBackend     : IRenderBackend;
{$ENDIF}

begin
  LogInit;
  LogMsg('EngineRun: start');

  { --------------------------------
    Platform + input initialization
    -------------------------------- }

  PlatformInit;
  LogMsg('PlatformInit complete');

  StateInit;
  LogMsg('StateInit complete');

  InputInit;
  LogMsg('InputInit complete');

  SoundInit;

  { --------------------------------
    Text rendering pipeline
    -------------------------------- }

  TextSurface  := TTextSurface.Create(80, 25);
  TextRenderer := TTextRenderer.Create(TextSurface);
  TextBackend  := TTextBackend.Create(TextSurface);

  SetTextRenderer(TextRenderer);
  SetTextBackend(TextBackend);

  { --------------------------------
    Basic2D pipeline (single owner)
    -------------------------------- }

  Basic2DDesc  := GetBasic2DSize;
  Surf2DInst   := TSurf2D.Create(Basic2DDesc.Width, Basic2DDesc.Height);
  Basic2DRender := TBasic2DRenderer.Create(Surf2DInst);

{$IFDEF GO32V2}
  VGABackend  := TVGABackend.Create(Surf2DInst);
  SVGABackend := TSVGABackend.Create(Surf2DInst);

  if SVGAAvailable then
  begin
    LogMsg('SVGAAvailable returned TRUE');
    StateSetString('SVGA_AVAILABLE', '1');

    { 🔴 AutoBackend OWNS the backends }
    Basic2DBackend := TAutoBackend.Create(
      SVGABackend,
      VGABackend,
      'SVGA_ACTIVE',
      '1'
    );
  end
  else
  begin
    Basic2DBackend := VGABackend;
  end;
{$ELSE}
  SDLBackend := TSDLBackend.Create(Surf2DInst);
  Basic2DBackend := SDLBackend;
{$ENDIF}

  SetBasic2DRenderer(Basic2DRender);
  SetBasic2DBackend(Basic2DBackend);

  { --------------------------------
    Run application
    -------------------------------- }

  LogMsg('Entering AppEntry');
  AppEntry;
  LogMsg('AppEntry returned');

  { --------------------------------
    Shutdown (SINGLE OWNER)
    -------------------------------- }

  { 🔴 ONLY shut down the active backend }
  if Assigned(Basic2DBackend) then
    Basic2DBackend.Shutdown;

  SoundShutdown;

  Surf2DInst.Free;

  { Shut down text backend last }
  if Assigned(TextBackend) then
    TextBackend.Shutdown;

  TextSurface.Free;

  InputShutdown;
  StateShutdown;
  PlatformShutdown;

  LogMsg('Engine shutdown complete');
  LogDone;
end;

end.
