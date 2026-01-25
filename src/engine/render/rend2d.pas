unit Rend2D;

{$MODE OBJFPC}

interface

uses
  Render,
  Surf2D,
  LineAsm;

type
  TBasic2DRenderer = class(TInterfacedObject, IBasic2DRender, IRaw2DRender)
  private
    FSurface : TSurf2D;
    FDesc    : TSurfaceDesc;

    function GetSurface: TSurfaceDesc;
    function GetRawSurface: TRawSurface;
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
    property RawSurface: TRawSurface read GetRawSurface;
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

function TBasic2DRenderer.GetRawSurface: TRawSurface;
begin
  Result := FSurface.Raw;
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
  w, h: Integer;
begin
  w := FSurface.Width;
  h := FSurface.Height;
  if (X1 >= 0) and (X1 < w) and (Y1 >= 0) and (Y1 < h) and
     (X2 >= 0) and (X2 < w) and (Y2 >= 0) and (Y2 < h) then
  begin
    FastLine8Raw(FSurface.Pixels, w, X1, Y1, X2, Y2, Color);
    Exit;
  end;
  FastLine8Clipped(
    FSurface.Pixels,
    w,
    w,
    h,
    X1,
    Y1,
    X2,
    Y2,
    Color
  );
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
  row: LongInt;
  x0, y0, x1, y1: LongInt;
  surfW, surfH: LongInt;
  dstStride: LongInt;
  dstPtr: PByte;
begin
  surfW := FSurface.Width;
  surfH := FSurface.Height;
  x0 := X;
  y0 := Y;
  x1 := X + W;
  y1 := Y + H;
  if x0 < 0 then x0 := 0;
  if y0 < 0 then y0 := 0;
  if x1 > surfW then x1 := surfW;
  if y1 > surfH then y1 := surfH;
  if (x1 <= x0) or (y1 <= y0) then
    Exit;
  dstStride := surfW;
  for row := y0 to y1 - 1 do
  begin
    dstPtr := PByte(PtrUInt(FSurface.Pixels) + PtrUInt(row * dstStride + x0));
    FillChar(dstPtr^, x1 - x0, Color);
  end;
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
