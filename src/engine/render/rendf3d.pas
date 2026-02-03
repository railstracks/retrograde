unit RendF3D;

{$MODE OBJFPC}

interface

uses
  SysUtils,
  Render,
  Palette,
  S3DCore,
  S3DRas;

type
  TFill3DRenderer = class
  private
    FZB: TS3DZBuffer;
    procedure EnsureZ(W, H: Integer);
    procedure ClearZ;
  public
    procedure Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
  end;

implementation

procedure TFill3DRenderer.EnsureZ(W, H: Integer);
begin
  if (FZB.Width <> W) or (FZB.Height <> H) then
    S3DZInit(FZB, W, H);
end;

procedure TFill3DRenderer.ClearZ;
begin
  S3DZClear(FZB, High(TFixed));
end;

procedure TFill3DRenderer.Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
var
  i: Integer;
  tri: TS3DTri;
  rawRender: IRaw2DRender;
  raw: TRawSurface;
  rawPixels: PByte;
  rawStride: Integer;

  function Edge(Ax, Ay, Bx, By, Px, Py: Integer): Int64;
  begin
    Result := Int64(Py - Ay) * Int64(Bx - Ax) - Int64(Px - Ax) * Int64(By - Ay);
  end;

  function ShadeTriColor(const T: TS3DTri; W0, W1, W2, Area: Int64): Byte;
  var
    intensity: Int64;
    iFixed: TFixed;
    cnum: Int64;
    cval: Integer;
  begin
    if T.UseIntensity then
    begin
      intensity := (W0 * Int64(T.I0)) + (W1 * Int64(T.I1)) + (W2 * Int64(T.I2));
      iFixed := TFixed(intensity div Area);
      if iFixed < 0 then iFixed := 0;
      if iFixed > FP_ONE then iFixed := FP_ONE;
      Result := Palette.ShadeColor(T.BaseColor, iFixed);
      Exit;
    end;

    cnum := (W0 * Int64(T.C0)) + (W1 * Int64(T.C1)) + (W2 * Int64(T.C2));
    cval := Integer(cnum div Area);
    if cval < 0 then cval := 0;
    if cval > 255 then cval := 255;
    Result := Byte(cval);
  end;

  procedure FillTriRaw(const T: TS3DTri);
  var
    minX, maxX, minY, maxY: Integer;
    area, w0, w1, w2: Int64;
    x, y: Integer;
    z: TFixed;
    idx: Integer;
    znum: Int64;
    cval: Byte;
  begin
    area := Edge(T.X1, T.Y1, T.X2, T.Y2, T.X3, T.Y3);
    if area = 0 then
      Exit;

    minX := T.X1;
    if T.X2 < minX then minX := T.X2;
    if T.X3 < minX then minX := T.X3;
    maxX := T.X1;
    if T.X2 > maxX then maxX := T.X2;
    if T.X3 > maxX then maxX := T.X3;
    minY := T.Y1;
    if T.Y2 < minY then minY := T.Y2;
    if T.Y3 < minY then minY := T.Y3;
    maxY := T.Y1;
    if T.Y2 > maxY then maxY := T.Y2;
    if T.Y3 > maxY then maxY := T.Y3;

    if minX < 0 then minX := 0;
    if minY < 0 then minY := 0;
    if maxX >= FZB.Width then maxX := FZB.Width - 1;
    if maxY >= FZB.Height then maxY := FZB.Height - 1;

    for y := minY to maxY do
    begin
      for x := minX to maxX do
      begin
        w0 := Edge(T.X2, T.Y2, T.X3, T.Y3, x, y);
        w1 := Edge(T.X3, T.Y3, T.X1, T.Y1, x, y);
        w2 := Edge(T.X1, T.Y1, T.X2, T.Y2, x, y);
        if ((w0 >= 0) and (w1 >= 0) and (w2 >= 0)) or
           ((w0 <= 0) and (w1 <= 0) and (w2 <= 0)) then
        begin
          znum := (w0 * Int64(T.Z1)) + (w1 * Int64(T.Z2)) + (w2 * Int64(T.Z3));
          z := TFixed(znum div area);
          idx := y * FZB.Width + x;
          if z <= FZB.Z[idx] then
          begin
            FZB.Z[idx] := z;
            cval := ShadeTriColor(T, w0, w1, w2, area);
            rawPixels[y * rawStride + x] := cval;
          end;
        end;
      end;
    end;
  end;

  procedure FillTriPixel(const T: TS3DTri);
  var
    minX, maxX, minY, maxY: Integer;
    area, w0, w1, w2: Int64;
    x, y: Integer;
    z: TFixed;
    idx: Integer;
    znum: Int64;
    cval: Byte;
  begin
    area := Edge(T.X1, T.Y1, T.X2, T.Y2, T.X3, T.Y3);
    if area = 0 then
      Exit;

    minX := T.X1;
    if T.X2 < minX then minX := T.X2;
    if T.X3 < minX then minX := T.X3;
    maxX := T.X1;
    if T.X2 > maxX then maxX := T.X2;
    if T.X3 > maxX then maxX := T.X3;
    minY := T.Y1;
    if T.Y2 < minY then minY := T.Y2;
    if T.Y3 < minY then minY := T.Y3;
    maxY := T.Y1;
    if T.Y2 > maxY then maxY := T.Y2;
    if T.Y3 > maxY then maxY := T.Y3;

    if minX < 0 then minX := 0;
    if minY < 0 then minY := 0;
    if maxX >= FZB.Width then maxX := FZB.Width - 1;
    if maxY >= FZB.Height then maxY := FZB.Height - 1;

    for y := minY to maxY do
    begin
      for x := minX to maxX do
      begin
        w0 := Edge(T.X2, T.Y2, T.X3, T.Y3, x, y);
        w1 := Edge(T.X3, T.Y3, T.X1, T.Y1, x, y);
        w2 := Edge(T.X1, T.Y1, T.X2, T.Y2, x, y);
        if ((w0 >= 0) and (w1 >= 0) and (w2 >= 0)) or
           ((w0 <= 0) and (w1 <= 0) and (w2 <= 0)) then
        begin
          znum := (w0 * Int64(T.Z1)) + (w1 * Int64(T.Z2)) + (w2 * Int64(T.Z3));
          z := TFixed(znum div area);
          idx := y * FZB.Width + x;
          if z <= FZB.Z[idx] then
          begin
            FZB.Z[idx] := z;
            cval := ShadeTriColor(T, w0, w1, w2, area);
            R.Pixel(x, y, cval);
          end;
        end;
      end;
    end;
  end;
begin
  if R = nil then
    Exit;
  if Batch.Count <= 0 then
    Exit;

  if Supports(R, IRaw2DRender, rawRender) then
  begin
    raw := rawRender.RawSurface;
    if (raw.Pixels = nil) or (raw.Width <= 0) or (raw.Height <= 0) then
      Exit;
    rawPixels := raw.Pixels;
    rawStride := raw.Stride;
    EnsureZ(raw.Width, raw.Height);
    ClearZ;
    for i := 0 to Batch.Count - 1 do
    begin
      tri := Batch.Tris[i];
      FillTriRaw(tri);
    end;
    Exit;
  end;

  EnsureZ(R.Surface.Width, R.Surface.Height);
  ClearZ;
  for i := 0 to Batch.Count - 1 do
  begin
    tri := Batch.Tris[i];
    FillTriPixel(tri);
  end;
end;

end.
