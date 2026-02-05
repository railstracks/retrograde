unit S3DRas;

{$MODE OBJFPC}

interface

uses
  S3DCore;

type
  TS3DTri = record
    X1, Y1: Integer;
    X2, Y2: Integer;
    X3, Y3: Integer;
    Z1, Z2, Z3: TFixed;
    Color : Byte;
    C0, C1, C2: Byte;
    BaseColor: Byte;
    UseIntensity: Boolean;
    I0, I1, I2: TFixed;
    UsePhong: Boolean;
    Radiance: TFixed;
    NX1, NY1, NZ1: TFixed;
    NX2, NY2, NZ2: TFixed;
    NX3, NY3, NZ3: TFixed;
    WX1, WY1, WZ1: TFixed;
    WX2, WY2, WZ2: TFixed;
    WX3, WY3, WZ3: TFixed;
    U1, V1: TFixed;
    U2, V2: TFixed;
    U3, V3: TFixed;
    TexPixels: PByte;
    TexW: Integer;
    TexH: Integer;
    TexStride: Integer;
    HasTexture: Boolean;
  end;

  TS3DTriBatch = record
    Count: Integer;
    Tris : array of TS3DTri;
  end;

  TS3DZBuffer = record
    Width  : Integer;
    Height : Integer;
    Z      : array of TFixed;
    Stamp  : Cardinal;
    ClearValue : TFixed;
    StampBuf   : array of Cardinal;
  end;

procedure S3DTriBatchInit(var Batch: TS3DTriBatch; Capacity: Integer);
procedure S3DTriBatchClear(var Batch: TS3DTriBatch);
procedure S3DTriBatchAdd(var Batch: TS3DTriBatch; const Tri: TS3DTri);

procedure S3DZInit(var ZB: TS3DZBuffer; W, H: Integer);
procedure S3DZClear(var ZB: TS3DZBuffer; Value: TFixed);
function S3DZGet(const ZB: TS3DZBuffer; X, Y: Integer): TFixed; inline;
procedure S3DZSet(var ZB: TS3DZBuffer; X, Y: Integer; Z: TFixed); inline;
procedure S3DZFillTri(
  var ZB: TS3DZBuffer;
  X1, Y1: Integer; Z1: TFixed;
  X2, Y2: Integer; Z2: TFixed;
  X3, Y3: Integer; Z3: TFixed
);

implementation

procedure S3DTriBatchInit(var Batch: TS3DTriBatch; Capacity: Integer);
begin
  Batch.Count := 0;
  SetLength(Batch.Tris, Capacity);
end;

procedure S3DTriBatchClear(var Batch: TS3DTriBatch);
begin
  Batch.Count := 0;
end;

procedure S3DTriBatchAdd(var Batch: TS3DTriBatch; const Tri: TS3DTri);
var
  idx: Integer;
begin
  idx := Batch.Count;
  if idx >= Length(Batch.Tris) then
    Exit;
  Batch.Tris[idx] := Tri;
  Inc(Batch.Count);
end;

procedure S3DZInit(var ZB: TS3DZBuffer; W, H: Integer);
begin
  if W < 0 then W := 0;
  if H < 0 then H := 0;
  ZB.Width := W;
  ZB.Height := H;
  SetLength(ZB.Z, W * H);
  SetLength(ZB.StampBuf, W * H);
  ZB.Stamp := 1;
  ZB.ClearValue := High(TFixed);
end;

procedure S3DZClear(var ZB: TS3DZBuffer; Value: TFixed);
begin
  ZB.ClearValue := Value;
  Inc(ZB.Stamp);
  if ZB.Stamp = 0 then
  begin
    if Length(ZB.StampBuf) > 0 then
      FillChar(ZB.StampBuf[0], Length(ZB.StampBuf) * SizeOf(Cardinal), 0);
    ZB.Stamp := 1;
  end;
end;

function S3DZGet(const ZB: TS3DZBuffer; X, Y: Integer): TFixed; inline;
var
  idx: Integer;
begin
  idx := Y * ZB.Width + X;
  if ZB.StampBuf[idx] <> ZB.Stamp then
    Exit(ZB.ClearValue);
  Result := ZB.Z[idx];
end;

procedure S3DZSet(var ZB: TS3DZBuffer; X, Y: Integer; Z: TFixed); inline;
var
  idx: Integer;
begin
  idx := Y * ZB.Width + X;
  if ZB.StampBuf[idx] <> ZB.Stamp then
    ZB.StampBuf[idx] := ZB.Stamp;
  ZB.Z[idx] := Z;
end;

procedure S3DZFillTri(
  var ZB: TS3DZBuffer;
  X1, Y1: Integer; Z1: TFixed;
  X2, Y2: Integer; Z2: TFixed;
  X3, Y3: Integer; Z3: TFixed
);
var
  minX, maxX: Integer;
  minY, maxY: Integer;
  area: Int64;
  w0, w1, w2: Int64;
  x, y: Integer;
  z: TFixed;

  function Edge(Ax, Ay, Bx, By, Px, Py: Integer): Int64;
  begin
    Result := Int64(Py - Ay) * Int64(Bx - Ax) - Int64(Px - Ax) * Int64(By - Ay);
  end;

  function Min3(A, B, C: Integer): Integer;
  begin
    Result := A;
    if B < Result then Result := B;
    if C < Result then Result := C;
  end;

  function Max3(A, B, C: Integer): Integer;
  begin
    Result := A;
    if B > Result then Result := B;
    if C > Result then Result := C;
  end;
begin
  if (ZB.Width <= 0) or (ZB.Height <= 0) then
    Exit;

  area := Edge(X1, Y1, X2, Y2, X3, Y3);
  if area = 0 then
    Exit;

  minX := Min3(X1, X2, X3);
  maxX := Max3(X1, X2, X3);
  minY := Min3(Y1, Y2, Y3);
  maxY := Max3(Y1, Y2, Y3);

  if minX < 0 then minX := 0;
  if minY < 0 then minY := 0;
  if maxX >= ZB.Width then maxX := ZB.Width - 1;
  if maxY >= ZB.Height then maxY := ZB.Height - 1;

  for y := minY to maxY do
  begin
    for x := minX to maxX do
    begin
      w0 := Edge(X2, Y2, X3, Y3, x, y);
      w1 := Edge(X3, Y3, X1, Y1, x, y);
      w2 := Edge(X1, Y1, X2, Y2, x, y);
      if ((w0 >= 0) and (w1 >= 0) and (w2 >= 0)) or
         ((w0 <= 0) and (w1 <= 0) and (w2 <= 0)) then
      begin
        z := TFixed((w0 * Z1 + w1 * Z2 + w2 * Z3) div area);
        if z <= S3DZGet(ZB, x, y) then
          S3DZSet(ZB, x, y, z);
      end;
    end;
  end;
end;

end.
