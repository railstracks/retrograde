unit EngPlat;

{$MODE OBJFPC}

interface

procedure PlatformInit;
procedure PlatformShutdown;
function PlatformName: PChar;

implementation

{$IFDEF GO32V2}
uses
  Dos;
{$ENDIF}

procedure PlatformInit;
begin
  { 
    Platform-level initialization.
    Later:
    - Video mode setup (DOS)
    - Terminal setup (Linux)
  }
end;

procedure PlatformShutdown;
begin
  {
    Platform-level cleanup.
    Later:
    - Restore text mode
    - Release system resources
  }
end;

function PlatformName: PChar;
begin
  {$IFDEF GO32V2}
    PlatformName := 'DOS (GO32V2)';
  {$ELSE}
    {$IFDEF LINUX}
      PlatformName := 'Linux';
    {$ELSE}
      PlatformName := 'Unknown';
    {$ENDIF}
  {$ENDIF}
end;

end.
