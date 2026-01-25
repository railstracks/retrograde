program VGA2D;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  VgaApp;

begin
  SetBasic2DSize(320, 200);
  SetBasic2DVideoMode(vmVGA);
  EngineRun(@AppVGA);
end.
