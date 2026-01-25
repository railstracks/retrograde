program CGA2D;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  CgaApp;

begin
  SetBasic2DSize(320, 200);
  SetBasic2DVideoMode(vmCGA);
  EngineRun(@AppCGA);
end.
