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
    procedure Blit(const Src: TRawSurface; X, Y: LongInt);
    procedure BlitTransparent(const Src: TRawSurface; X, Y: LongInt; Transparent: Byte);
    procedure Tile(const Src: TRawSurface; X, Y, W, H: LongInt);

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

procedure TBasic2DRenderer.Blit(const Src: TRawSurface; X, Y: LongInt);
var
  sx, sy : Integer;
  dx, dy : Integer;
  copyW  : Integer;
  copyH  : Integer;
  row    : Integer;
  srcPtr : PByte;
  dstPtr : PByte;
  dstStride : Integer;
begin
  if (Src.Pixels = nil) or (Src.Width <= 0) or (Src.Height <= 0) then
    Exit;

  dx := X;
  dy := Y;
  sx := 0;
  sy := 0;
  copyW := Src.Width;
  copyH := Src.Height;

  if dx < 0 then
  begin
    sx := -dx;
    copyW := copyW - sx;
    dx := 0;
  end;
  if dy < 0 then
  begin
    sy := -dy;
    copyH := copyH - sy;
    dy := 0;
  end;

  if dx + copyW > FSurface.Width then
    copyW := FSurface.Width - dx;
  if dy + copyH > FSurface.Height then
    copyH := FSurface.Height - dy;

  if (copyW <= 0) or (copyH <= 0) then
    Exit;

  dstStride := FSurface.Width;
  for row := 0 to copyH - 1 do
  begin
    srcPtr := PByte(PtrUInt(Src.Pixels) + PtrUInt((sy + row) * Src.Stride + sx));
    dstPtr := PByte(PtrUInt(FSurface.Pixels) + PtrUInt((dy + row) * dstStride + dx));
    Move(srcPtr^, dstPtr^, copyW);
  end;
end;

procedure TBasic2DRenderer.BlitTransparent(
  const Src: TRawSurface;
  X, Y: LongInt;
  Transparent: Byte
);
var
  sx, sy : Integer;
  dx, dy : Integer;
  copyW  : Integer;
  copyH  : Integer;
  row    : Integer;
  col    : Integer;
  srcPtr : PByte;
  dstPtr : PByte;
  dstStride : Integer;
  val    : Byte;
begin
  if (Src.Pixels = nil) or (Src.Width <= 0) or (Src.Height <= 0) then
    Exit;

  dx := X;
  dy := Y;
  sx := 0;
  sy := 0;
  copyW := Src.Width;
  copyH := Src.Height;

  if dx < 0 then
  begin
    sx := -dx;
    copyW := copyW - sx;
    dx := 0;
  end;
  if dy < 0 then
  begin
    sy := -dy;
    copyH := copyH - sy;
    dy := 0;
  end;

  if dx + copyW > FSurface.Width then
    copyW := FSurface.Width - dx;
  if dy + copyH > FSurface.Height then
    copyH := FSurface.Height - dy;

  if (copyW <= 0) or (copyH <= 0) then
    Exit;

  dstStride := FSurface.Width;
  for row := 0 to copyH - 1 do
  begin
    srcPtr := PByte(PtrUInt(Src.Pixels) + PtrUInt((sy + row) * Src.Stride + sx));
    dstPtr := PByte(PtrUInt(FSurface.Pixels) + PtrUInt((dy + row) * dstStride + dx));
    for col := 0 to copyW - 1 do
    begin
      val := srcPtr[col];
      if val <> Transparent then
        dstPtr[col] := val;
    end;
  end;
end;

procedure TBasic2DRenderer.Tile(const Src: TRawSurface; X, Y, W, H: LongInt);
var
  tx, ty : Integer;
  xEnd   : Integer;
  yEnd   : Integer;
begin
  if (Src.Pixels = nil) or (Src.Width <= 0) or (Src.Height <= 0) then
    Exit;

  xEnd := X + W;
  yEnd := Y + H;
  ty := Y;
  while ty < yEnd do
  begin
    tx := X;
    while tx < xEnd do
    begin
      Blit(Src, tx, ty);
      Inc(tx, Src.Width);
    end;
    Inc(ty, Src.Height);
  end;
end;

end.
