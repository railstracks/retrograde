unit Math3D;

{$MODE OBJFPC}

interface

uses
  Math;

type
  TFixed = LongInt;

  TVec3 = record
    X, Y, Z: TFixed;
  end;

  TMat3 = array[0..2, 0..2] of TFixed;
  TMat4 = array[0..3, 0..3] of TFixed;

const
  FP_SHIFT = 16;
  FP_ONE   = 1 shl FP_SHIFT;

function FixedFromInt(V: LongInt): TFixed; inline;
function FixedFromFloat(V: Double): TFixed;
function FixedToInt(V: TFixed): LongInt; inline;
function FixedMul(A, B: TFixed): TFixed; inline;
function FixedDiv(A, B: TFixed): TFixed; inline;

function Vec3(X, Y, Z: TFixed): TVec3; inline;
function Vec3Add(const A, B: TVec3): TVec3; inline;
function Vec3Sub(const A, B: TVec3): TVec3; inline;
function Vec3Scale(const V: TVec3; S: TFixed): TVec3; inline;
function Vec3Dot(const A, B: TVec3): TFixed;
function Vec3Cross(const A, B: TVec3): TVec3;

function Mat3Identity: TMat3;
function Mat4Identity: TMat4;
function Mat3MulVec3(const M: TMat3; const V: TVec3): TVec3;
function Mat3RotateY(Angle: TFixed): TMat3;

implementation

function FixedFromInt(V: LongInt): TFixed; inline;
begin
  Result := V shl FP_SHIFT;
end;

function FixedFromFloat(V: Double): TFixed;
begin
  Result := Round(V * FP_ONE);
end;

function FixedToInt(V: TFixed): LongInt; inline;
begin
  Result := V shr FP_SHIFT;
end;

function FixedMul(A, B: TFixed): TFixed; inline;
begin
  Result := (Int64(A) * Int64(B)) shr FP_SHIFT;
end;

function FixedDiv(A, B: TFixed): TFixed; inline;
begin
  if B = 0 then
    Exit(0);
  Result := (Int64(A) shl FP_SHIFT) div B;
end;

function Vec3(X, Y, Z: TFixed): TVec3; inline;
begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
end;

function Vec3Add(const A, B: TVec3): TVec3; inline;
begin
  Result.X := A.X + B.X;
  Result.Y := A.Y + B.Y;
  Result.Z := A.Z + B.Z;
end;

function Vec3Sub(const A, B: TVec3): TVec3; inline;
begin
  Result.X := A.X - B.X;
  Result.Y := A.Y - B.Y;
  Result.Z := A.Z - B.Z;
end;

function Vec3Scale(const V: TVec3; S: TFixed): TVec3; inline;
begin
  Result.X := FixedMul(V.X, S);
  Result.Y := FixedMul(V.Y, S);
  Result.Z := FixedMul(V.Z, S);
end;

function Vec3Dot(const A, B: TVec3): TFixed;
begin
  Result := FixedMul(A.X, B.X) + FixedMul(A.Y, B.Y) + FixedMul(A.Z, B.Z);
end;

function Vec3Cross(const A, B: TVec3): TVec3;
begin
  Result.X := FixedMul(A.Y, B.Z) - FixedMul(A.Z, B.Y);
  Result.Y := FixedMul(A.Z, B.X) - FixedMul(A.X, B.Z);
  Result.Z := FixedMul(A.X, B.Y) - FixedMul(A.Y, B.X);
end;

function Mat3Identity: TMat3;
var
  i, j: Integer;
begin
  for i := 0 to 2 do
    for j := 0 to 2 do
      if i = j then
        Result[i, j] := FP_ONE
      else
        Result[i, j] := 0;
end;

function Mat4Identity: TMat4;
var
  i, j: Integer;
begin
  for i := 0 to 3 do
    for j := 0 to 3 do
      if i = j then
        Result[i, j] := FP_ONE
      else
        Result[i, j] := 0;
end;

function Mat3MulVec3(const M: TMat3; const V: TVec3): TVec3;
begin
  Result.X := FixedMul(M[0, 0], V.X) + FixedMul(M[0, 1], V.Y) + FixedMul(M[0, 2], V.Z);
  Result.Y := FixedMul(M[1, 0], V.X) + FixedMul(M[1, 1], V.Y) + FixedMul(M[1, 2], V.Z);
  Result.Z := FixedMul(M[2, 0], V.X) + FixedMul(M[2, 1], V.Y) + FixedMul(M[2, 2], V.Z);
end;

function Mat3RotateY(Angle: TFixed): TMat3;
var
  c, s: TFixed;
  a: Double;
begin
  a := Angle / FP_ONE;
  c := FixedFromFloat(Cos(a));
  s := FixedFromFloat(Sin(a));

  Result := Mat3Identity;
  Result[0, 0] := c;
  Result[0, 2] := s;
  Result[2, 0] := -s;
  Result[2, 2] := c;
end;

end.
