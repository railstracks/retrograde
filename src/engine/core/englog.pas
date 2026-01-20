unit EngLog;

{$MODE OBJFPC}

interface

procedure LogInit;
procedure LogDone;
procedure LogMsg(const S: string);

implementation

uses
  SysUtils;

var
  LogFile : Text;
  LogOpen : Boolean = False;

procedure LogInit;
begin
  if LogOpen then Exit;

  Assign(LogFile, 'retrograde.log');
  {$I-}
  Append(LogFile);
  if IOResult <> 0 then
    Rewrite(LogFile);
  {$I+}

  LogOpen := True;
  LogMsg('--- Log started ---');
end;

procedure LogDone;
begin
  if not LogOpen then Exit;
  LogMsg('--- Log ended ---');
  Close(LogFile);
  LogOpen := False;
end;

procedure LogMsg(const S: string);
begin
  if not LogOpen then Exit;
  WriteLn(LogFile, FormatDateTime('hh:nn:ss.zzz', Now), ' | ', S);
  Flush(LogFile);
end;

end.
