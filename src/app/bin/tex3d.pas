program Tex3D;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  TexApp;

begin
  SetBasic2DSize(640, 480);
  SetBasic2DVideoMode(vmSVGA);
  EngineRun(@AppTex);
end.
