program Game;

{$MODE OBJFPC}

uses
  Engine,
  EngSound,
  EngSndTy,
  RendCfg,
  HelloApp;

begin
  SetBasic2DSize(640, 480);
  SetBasic2DVideoMode(vmSVGA);
  SoundSetMode(EngSndTy.smSB16);
  EngineRun(@AppMain);
end.
