program Game;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  HelloApp;

begin
  SetBasic2DSize(640, 480);
  EngineRun(@AppMain);
end.
