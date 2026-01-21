program Wire3D;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  WireApp;

begin
  SetBasic2DSize(640, 480);
  SetBasic2DVideoMode(vmSVGA);
  EngineRun(@AppWire);
end.
