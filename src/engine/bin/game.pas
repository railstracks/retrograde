program Game;

{$MODE OBJFPC}

uses
  Engine,
  EngSound,
  RendCfg,
  HelloApp;

begin
  SetBasic2DSize(640, 480);
  SoundSetMode(smSB16);
  EngineRun(@AppMain);
end.
