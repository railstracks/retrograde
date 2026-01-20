unit RendText;

{$MODE OBJFPC}

interface

uses
  Render,
  SurfText;

type
  TTextRenderer = class(TInterfacedObject, ITextRender)
  private
    FSurface : TTextSurface;
  public
    constructor Create(ASurface: TTextSurface);

    { ITextRender }
    procedure Clear(Color: Byte);

    procedure PutChar(
      X, Y  : Integer;
      Ch    : Char;
      Color : Byte
    );

    procedure DrawString(
      X, Y  : Integer;
      const S : String;
      Color   : Byte
    );

    function Surface: TSurfaceDesc;
  end;

implementation

{ ---------------- Lifecycle ---------------- }

constructor TTextRenderer.Create(ASurface: TTextSurface);
begin
  inherited Create;
  FSurface := ASurface;
end;

{ ---------------- ITextRender ---------------- }

procedure TTextRenderer.Clear(Color: Byte);
begin
  FSurface.Clear(Color);
end;

procedure TTextRenderer.PutChar(
  X, Y  : Integer;
  Ch    : Char;
  Color : Byte
);
begin
  FSurface.SetCell(X, Y, Ch, Color);
end;

procedure TTextRenderer.DrawString(
  X, Y  : Integer;
  const S : String;
  Color   : Byte
);
var
  i: Integer;
begin
  for i := 1 to Length(S) do
    FSurface.SetCell(X + i - 1, Y, S[i], Color);
end;

function TTextRenderer.Surface: TSurfaceDesc;
begin
  Result := FSurface.Desc;
end;

end.
