unit BackText;

{$MODE OBJFPC}

interface

uses
  Render,
  SurfText;

type
  TTextBackend = class(TInterfacedObject, IRenderBackend)
  private
    FSurface : TTextSurface;
  public
    constructor Create(ASurface: TTextSurface);

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

implementation

{$IFDEF GO32V2}
uses
  Crt;
{$ELSE}
uses
  SysUtils;
{$ENDIF}

{ ---------------- Lifecycle ---------------- }

constructor TTextBackend.Create(ASurface: TTextSurface);
begin
  inherited Create;
  FSurface := ASurface;
end;

procedure TTextBackend.Init(const Desc: TSurfaceDesc);
begin
{$IFDEF GO32V2}
  ClrScr;
  CursorOff;
{$ELSE}
  { Clear screen, home cursor }
  Write(#27'[2J');
  Write(#27'[H');

  { Hide cursor }
  Write(#27'[?25l');
{$ENDIF}
end;

procedure TTextBackend.Shutdown;
begin
{$IFDEF GO32V2}
  TextColor(LightGray);
  CursorOn;
  Flush(Output);
{$ELSE}
  { Show cursor }
  Write(#27'[?25h');
  Write(#27'[0m');   { reset attributes, good hygiene }
  Write(#27'[H');    { move cursor somewhere sane }
  Flush(Output);
{$ENDIF}
end;

{ ---------------- Presentation ---------------- }

procedure TTextBackend.Present;
var
  x, y : Integer;
  cell : TTextCell;
{$IFNDEF GO32V2}
  curColor : Integer;
{$ENDIF}
begin
{$IFDEF GO32V2}

  for y := 1 to FSurface.Height do
  begin
    GotoXY(1, y);
    for x := 1 to FSurface.Width - 1 do
    begin
      cell := FSurface.GetCell(x, y);
      TextColor(cell.Color);
      Write(cell.Ch);
    end;
  end;

{$ELSE}

  curColor := -1;
  Write(#27'[H'); { cursor home }

  for y := 1 to FSurface.Height do
  begin
    for x := 1 to FSurface.Width - 1 do
    begin
      cell := FSurface.GetCell(x, y);

      if cell.Color <> curColor then
      begin
        { Map DOS color 0–15 to ANSI 30–37 / 90–97 }
        if cell.Color < 8 then
          Write(#27'[', 30 + cell.Color, 'm')
        else
          Write(#27'[', 90 + (cell.Color - 8), 'm');

        curColor := cell.Color;
      end;

      Write(cell.Ch);
    end;
    WriteLn;
  end;

  { Reset attributes }
  Write(#27'[0m');

{$ENDIF}
end;

end.
