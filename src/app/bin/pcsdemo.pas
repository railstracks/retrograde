program PCSDemo;

{$MODE OBJFPC}

uses
  Engine,
  EngSound,
  EngSndTy,
  PcsApp;

begin
  SoundSetMode(EngSndTy.smPCSpeaker);
  EngineRun(@AppPCS);
end.
