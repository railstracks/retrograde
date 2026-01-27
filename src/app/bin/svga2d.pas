program SVGA2D;

{$MODE OBJFPC}

uses
  Engine,
  EngSound,
  EngSndTy,
  RendCfg,
  SvgaApp;

begin
  SetBasic2DSize(640, 480);
  SetBasic2DVideoMode(vmSVGA);
  SetBasic2DVSyncEnabled(True);
  SoundSetMode(EngSndTy.smSB16);
  EngineRun(@AppSVGA);
end.
