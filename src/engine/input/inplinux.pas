unit InpLinux;

{$MODE OBJFPC}

interface

uses
  InpState;

procedure Init;
procedure Shutdown;
procedure Poll(var State: TInpState);

implementation

uses
  BaseUnix, Unix;

const
  JS_EVENT_BUTTON = $01;
  JS_EVENT_AXIS   = $02;
  JS_EVENT_INIT   = $80;

type
  TJsEvent = packed record
    time  : LongWord;
    value : SmallInt;
    etype : Byte;
    number: Byte;
  end;

var
  jsfd : cint = -1;

procedure Init;
begin
  jsfd := fpOpen('/dev/input/js0', O_RDONLY or O_NONBLOCK);
end;

procedure Shutdown;
begin
  if jsfd >= 0 then
    fpClose(jsfd);
  jsfd := -1;
end;

procedure Poll(var State: TInpState);
var
  ev : TJsEvent;
begin
  if jsfd < 0 then
    Exit;

  while fpRead(jsfd, ev, SizeOf(ev)) = SizeOf(ev) do
  begin
    case ev.etype and not JS_EVENT_INIT of

      JS_EVENT_AXIS:
        if ev.number < MAX_AXES then
        begin
          State.Axes[ev.number].Value := ev.value;
          State.Axes[ev.number].Present := True;
          if ev.number + 1 > State.AxisCount then
            State.AxisCount := ev.number + 1;
        end;

      JS_EVENT_BUTTON:
        if ev.number < MAX_BUTTONS then
        begin
          State.Buttons[ev.number].Pressed := ev.value <> 0;
          State.Buttons[ev.number].Present := True;
          if ev.number + 1 > State.ButtonCount then
            State.ButtonCount := ev.number + 1;
        end;

    end;
  end;
end;

end.
