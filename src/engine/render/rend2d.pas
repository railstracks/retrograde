unit Rend2D;

{$MODE OBJFPC}

interface

uses
  Render,
  Surf2D;

type
  TBasic2DRenderer = class(TInterfacedObject, IBasic2DRender)
  private
    FSurface : TSurf2D;
    FDesc    : TSurfaceDesc;

    function GetSurface: TSurfaceDesc;
  public
    constructor Create(ASurface: TSurf2D);

    { IBasic2DRender }
    procedure Clear(Color: Byte);
    procedure Pixel(X, Y: LongInt; Color: Byte);
    procedure Line(X1, Y1, X2, Y2: LongInt; Color: Byte);
    procedure Rect(X, Y, W, H: LongInt; Color: Byte);
    procedure FillRect(X, Y, W, H: LongInt; Color: Byte);

    property Surface: TSurfaceDesc read GetSurface;
  end;

implementation

{ ---------------- Lifecycle ---------------- }

constructor TBasic2DRenderer.Create(ASurface: TSurf2D);
begin
  inherited Create;
  FSurface := ASurface;

  FDesc.Width  := ASurface.Width;
  FDesc.Height := ASurface.Height;
end;

function TBasic2DRenderer.GetSurface: TSurfaceDesc;
begin
  Result := FDesc;
end;

{ ---------------- Frame ops ---------------- }

procedure TBasic2DRenderer.Clear(Color: Byte);
begin
  FSurface.Clear(Color);
end;

{ ---------------- Pixel ops ---------------- }

procedure TBasic2DRenderer.Pixel(X, Y: LongInt; Color: Byte);
begin
  FSurface.SetPixel(X, Y, Color);
end;

{ ---------------- Primitives ---------------- }

procedure TBasic2DRenderer.Line(X1, Y1, X2, Y2: LongInt; Color: Byte);
var
  dx, dy, sx, sy, err, e2: LongInt;
begin
  dx := Abs(X2 - X1);
  dy := Abs(Y2 - Y1);

  if X1 < X2 then sx := 1 else sx := -1;
  if Y1 < Y2 then sy := 1 else sy := -1;

  err := dx - dy;

  while True do
  begin
    Pixel(X1, Y1, Color);
    if (X1 = X2) and (Y1 = Y2) then Break;

    e2 := err shl 1;

    if e2 > -dy then
    begin
      err := err - dy;
      X1 := X1 + sx;
    end;

    if e2 < dx then
    begin
      err := err + dx;
      Y1 := Y1 + sy;
    end;
  end;
end;

procedure TBasic2DRenderer.Rect(X, Y, W, H: LongInt; Color: Byte);
begin
  Line(X, Y, X + W - 1, Y, Color);
  Line(X, Y, X, Y + H - 1, Color);
  Line(X + W - 1, Y, X + W - 1, Y + H - 1, Color);
  Line(X, Y + H - 1, X + W - 1, Y + H - 1, Color);
end;

procedure TBasic2DRenderer.FillRect(X, Y, W, H: LongInt; Color: Byte);
var
  i, j: LongInt;
begin
  for j := 0 to H - 1 do
    for i := 0 to W - 1 do
      Pixel(X + i, Y + j, Color);
end;

end.
