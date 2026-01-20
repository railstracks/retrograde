unit InpKeySDL;

{$MODE OBJFPC}

interface

procedure Init;
procedure Shutdown;
procedure Poll;

function KeyPressed: Boolean;
function ReadKey: Char;

implementation

uses
  sdl2,
  SdlCore;

const
  KEYBUF_SIZE = 64;

var
  KeyBuf  : array[0..KEYBUF_SIZE-1] of Char;
  KeyHead : Integer = 0;
  KeyTail : Integer = 0;

procedure EnqueueKey(ch: Char);
var
  next: Integer;
begin
  next := (KeyTail + 1) mod KEYBUF_SIZE;
  if next = KeyHead then
    Exit; { buffer full }

  KeyBuf[KeyTail] := ch;
  KeyTail := next;
end;

function MapKey(const Sym: TSDL_KeyCode): Char;
begin
  case Sym of
    SDLK_UP:        Exit(#72);
    SDLK_DOWN:      Exit(#80);
    SDLK_LEFT:      Exit(#75);
    SDLK_RIGHT:     Exit(#77);
    SDLK_RETURN:    Exit(#13);
    SDLK_KP_ENTER:  Exit(#13);
    SDLK_ESCAPE:    Exit(#27);
    SDLK_BACKSPACE: Exit(#8);
    SDLK_TAB:       Exit(#9);
  end;

  if (Sym >= 32) and (Sym <= 126) then
    Exit(Char(Sym));

  Result := #0;
end;

procedure Init;
begin
  SdlAcquire;
  KeyHead := 0;
  KeyTail := 0;
end;

procedure Shutdown;
begin
  SdlRelease;
end;

procedure Poll;
var
  ev : TSDL_Event;
  ch : Char;
begin
  if not SdlIsReady then
    Exit;

  while SDL_PollEvent(@ev) <> 0 do
  begin
    case TSDL_EventType(ev.type_) of
      SDL_KEYDOWN:
        begin
          ch := MapKey(ev.key.keysym.sym);
          if ch <> #0 then
            EnqueueKey(ch);
        end;
      SDL_QUITEV:
        EnqueueKey(#27);
    end;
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
