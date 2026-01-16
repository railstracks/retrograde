unit InpKey;

{$MODE OBJFPC}

interface

procedure KeyInit;
procedure KeyShutdown;
procedure KeyPoll;

function IsDown(Key: Char): Boolean;

implementation

{$IFDEF GO32V2}
uses
  Crt;
{$ELSE}
uses
  InpKeyLi;
{$ENDIF}

const
  MAX_KEYS = 256;

var
  KeyState : array[0..MAX_KEYS-1] of Boolean;

procedure KeyInit;
begin
  FillChar(KeyState, SizeOf(KeyState), 0);

{$IFNDEF GO32V2}
  InpKeyLi.Init;
{$ENDIF}
end;

procedure KeyShutdown;
begin
{$IFNDEF GO32V2}
  InpKeyLi.Shutdown;
{$ENDIF}
end;

procedure KeyPoll;
var
  ch : Char;
begin
  { Clear previous frame's key presses }
  FillChar(KeyState, SizeOf(KeyState), 0);

{$IFDEF GO32V2}
  while Crt.KeyPressed do
  begin
    ch := Crt.ReadKey;
    KeyState[Ord(ch)] := True;
  end;
{$ELSE}
  InpKeyLi.Poll;
  while InpKeyLi.KeyPressed do
  begin
    ch := InpKeyLi.ReadKey;
    KeyState[Ord(ch)] := True;
  end;
{$ENDIF}
end;

function IsDown(Key: Char): Boolean;
begin
  Result := KeyState[Ord(Key)];
end;

end.
