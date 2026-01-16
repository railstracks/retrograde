unit ScrMgr;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState;

procedure SetScreen(NewScreen: TScreen);
procedure UpdateCurrentScreen(const Input: TInpState);
procedure RenderCurrentScreen;
procedure ClearScreen;

function HasScreen: Boolean;

implementation

var
  CurrentScreen: TScreen = nil;

procedure SetScreen(NewScreen: TScreen);
begin
  { Leave and destroy old screen }
  if Assigned(CurrentScreen) then
  begin
    CurrentScreen.Leave;
    CurrentScreen.Free;
  end;

  CurrentScreen := NewScreen;

  { Enter new screen }
  if Assigned(CurrentScreen) then
    CurrentScreen.Enter;
end;

procedure UpdateCurrentScreen(const Input: TInpState);
begin
  if Assigned(CurrentScreen) then
    CurrentScreen.Update(Input);
end;

procedure RenderCurrentScreen;
begin
  if Assigned(CurrentScreen) then
    CurrentScreen.Render;
end;

procedure ClearScreen;
begin
  if Assigned(CurrentScreen) then
  begin
    CurrentScreen.Leave;
    CurrentScreen.Free;
    CurrentScreen := nil;
  end;
end;

function HasScreen: Boolean;
begin
  HasScreen := Assigned(CurrentScreen);
end;

end.
