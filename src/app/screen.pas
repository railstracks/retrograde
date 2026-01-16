unit Screen;

{$MODE OBJFPC}

interface

uses
  InpState;

type
  TScreen = class
  public
    { Called once when the screen becomes active }
    procedure Enter; virtual;

    { Called once when the screen is about to be replaced }
    procedure Leave; virtual;

    { Called every frame; handle input and update state }
    procedure Update(const Input: TInpState); virtual;

    { Called every frame; draw the screen }
    procedure Render; virtual;
  end;

implementation

procedure TScreen.Enter;
begin
  { Default: do nothing }
end;

procedure TScreen.Leave;
begin
  { Default: do nothing }
end;

procedure TScreen.Update(const Input: TInpState);
begin
  { Default: do nothing }
end;

procedure TScreen.Render;
begin
  { Default: do nothing }
end;

end.
