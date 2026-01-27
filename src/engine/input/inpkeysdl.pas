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
    SDLK_HOME:      Exit(#71);
    SDLK_END:       Exit(#79);
    SDLK_PAGEUP:    Exit(#73);
    SDLK_PAGEDOWN:  Exit(#81);
    SDLK_INSERT:    Exit(#82);
    SDLK_DELETE:    Exit(#83);
    SDLK_RETURN:    Exit(#13);
    SDLK_KP_ENTER:  Exit(#13);
    SDLK_ESCAPE:    Exit(#27);
    SDLK_BACKSPACE: Exit(#8);
    SDLK_TAB:       Exit(#9);
    SDLK_LCTRL:     Exit(#29);
    SDLK_RCTRL:     Exit(#29);
    SDLK_LSHIFT:    Exit(#42);
    SDLK_RSHIFT:    Exit(#54);
    SDLK_LALT:      Exit(#56);
    SDLK_RALT:      Exit(#56);
    SDLK_F1:        Exit(#59);
    SDLK_F2:        Exit(#60);
    SDLK_F3:        Exit(#61);
    SDLK_F4:        Exit(#62);
    SDLK_F5:        Exit(#63);
    SDLK_F6:        Exit(#64);
    SDLK_F7:        Exit(#65);
    SDLK_F8:        Exit(#66);
    SDLK_F9:        Exit(#67);
    SDLK_F10:       Exit(#68);
    SDLK_F11:       Exit(#133);
    SDLK_F12:       Exit(#134);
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
