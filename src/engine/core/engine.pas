unit Engine;

{$MODE OBJFPC}

interface

type
  TAppEntry = procedure;

procedure EngineRun(AppEntry: TAppEntry);

implementation

uses
  EngPlat,
  EngInp;

procedure EngineRun(AppEntry: TAppEntry);
begin
  PlatformInit;
  InputInit;

  AppEntry;

  InputShutdown;
  PlatformShutdown;
end;

end.
