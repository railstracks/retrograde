unit Screen;

{$MODE OBJFPC}

interface

uses
  InpState,
  Render;

type
  TScreen = class
  public
    constructor Create; virtual;

    { Called once when the screen becomes active }
    procedure Enter; virtual;

    { Called once when the screen is about to be replaced }
    procedure Leave; virtual;

    { Called every frame; handle input and update state }
    procedure Update(const Input: TInpState); virtual;

    { Render entry points (engine will call the appropriate one) }
    procedure RenderText(const R: ITextRender); virtual;
    procedure RenderBasic2D(const R: IBasic2DRender); virtual;
  end;

implementation

constructor TScreen.Create;
begin
  inherited Create;
end;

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

procedure TScreen.RenderText(const R: ITextRender);
begin
  { Default: do nothing }
end;

procedure TScreen.RenderBasic2D(const R: IBasic2DRender);
begin
  { Default: do nothing }
end;

end.
