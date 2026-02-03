program Solid3D;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  SolidApp;

begin
  SetBasic2DSize(640, 480);
  SetBasic2DVideoMode(vmSVGA);
  EngineRun(@AppSolid);
end.
