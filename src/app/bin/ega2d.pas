program EGA2D;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  EgaApp;

begin
  SetBasic2DSize(320, 200);
  SetBasic2DVideoMode(vmEGA);
  EngineRun(@AppEGA);
end.
