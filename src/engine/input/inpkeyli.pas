unit InpKeyLi;

{$MODE OBJFPC}

interface

procedure Init;
procedure Shutdown;
procedure Poll;

function KeyPressed: Boolean;
function ReadKey: Char;

implementation

uses
  BaseUnix, Termio;

const
  KEYBUF_SIZE = 32;

var
  KeyBuf   : array[0..KEYBUF_SIZE-1] of Char;
  KeyHead  : Integer = 0;
  KeyTail  : Integer = 0;

  EscState : Integer = 0;
  OldTerm  : termios;

{ ---------------- Internal helpers ---------------- }

procedure EnqueueKey(ch: Char);
var
  next: Integer;
begin
  next := (KeyTail + 1) mod KEYBUF_SIZE;
  if next = KeyHead then
    Exit; { buffer full, drop key }

  KeyBuf[KeyTail] := ch;
  KeyTail := next;
end;

procedure ProcessChar(ch: Char);
begin
  case EscState of
    0:
      if ch = #27 then
        EscState := 1
      else
        EnqueueKey(ch);

    1:
      if ch = '[' then
        EscState := 2
      else
      begin
        EnqueueKey(#27);
        EscState := 0;
      end;

    2:
      begin
        case ch of
          'A': EnqueueKey(#72); { Up }
          'B': EnqueueKey(#80); { Down }
          'C': EnqueueKey(#77); { Right }
          'D': EnqueueKey(#75); { Left }
        end;
        EscState := 0;
      end;
  end;
end;

{ ---------------- Public API ---------------- }

procedure Init;
var
  NewTerm : termios;
  flags   : cint;
begin
  { Save terminal state }
  tcgetattr(StdInputHandle, OldTerm);
  NewTerm := OldTerm;

  { Raw-ish mode }
  NewTerm.c_lflag := NewTerm.c_lflag and not (ICANON or ECHO);
  tcsetattr(StdInputHandle, TCSANOW, NewTerm);

  { Non-blocking stdin }
  flags := fpFcntl(StdInputHandle, F_GETFL, 0);
  fpFcntl(StdInputHandle, F_SETFL, flags or O_NONBLOCK);

  { Reset buffer }
  KeyHead := 0;
  KeyTail := 0;
  EscState := 0;
end;

procedure Shutdown;
begin
  tcsetattr(StdInputHandle, TCSANOW, OldTerm);
end;

procedure Poll;
var
  ch : Char;
  r  : ssize_t;
begin
  while True do
  begin
    r := fpRead(StdInputHandle, ch, 1);
    if r <> 1 then
      Exit;

    ProcessChar(ch);
  end;
end;

function KeyPressed: Boolean;
begin
  Result := KeyHead <> KeyTail;
end;

function ReadKey: Char;
begin
  if KeyHead = KeyTail then
    Exit(#0);

  Result := KeyBuf[KeyHead];
  KeyHead := (KeyHead + 1) mod KEYBUF_SIZE;
end;

end.
