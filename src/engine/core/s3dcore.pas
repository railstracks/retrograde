unit S3DCore;

{$MODE OBJFPC}

interface

uses
  Math;

type
  TFixed = LongInt;

  TVec3 = record
    X, Y, Z: TFixed;
  end;

  TVec2 = record
    U, V: TFixed;
  end;

  TAABB = record
    Min: TVec3;
    Max: TVec3;
  end;

  TMat3 = array[0..2, 0..2] of TFixed;
  TMat4 = array[0..3, 0..3] of TFixed;

  TWRect = record
    X, Y, W, H: Integer;
  end;

  TCamera3D = class
  public
    Pos      : TVec3;
    Rot      : TVec3;
    Viewport : TWRect;
    Fov      : TFixed;
    constructor Create;
  end;

const
  FP_SHIFT = 16;
  FP_ONE   = 1 shl FP_SHIFT;

function FixedFromInt(V: LongInt): TFixed; inline;
function FixedFromFloat(V: Double): TFixed;
function FixedToInt(V: TFixed): LongInt; inline;
function FixedMul(A, B: TFixed): TFixed; inline;
function FixedDiv(A, B: TFixed): TFixed; inline;

function S3DRect(X, Y, W, H: Integer): TWRect;
function Vec3(X, Y, Z: TFixed): TVec3; inline;
function Vec2(U, V: TFixed): TVec2; inline;
function Vec3Add(const A, B: TVec3): TVec3; inline;
function Vec3Sub(const A, B: TVec3): TVec3; inline;
function Vec3Scale(const V: TVec3; S: TFixed): TVec3; inline;
function Vec3Min(const A, B: TVec3): TVec3; inline;
function Vec3Max(const A, B: TVec3): TVec3; inline;
function Vec3Dot(const A, B: TVec3): TFixed;
function Vec3Cross(const A, B: TVec3): TVec3;
function Vec3Length(const V: TVec3): TFixed;
function Vec3Normalize(const V: TVec3): TVec3;

function AABBMake(const MinV, MaxV: TVec3): TAABB; inline;
function AABBTranslate(const A: TAABB; const Offset: TVec3): TAABB; inline;

function Mat3Identity: TMat3;
function Mat4Identity: TMat4;
function Mat3MulVec3(const M: TMat3; const V: TVec3): TVec3;
function Mat3RotateX(Angle: TFixed): TMat3;
function Mat3RotateY(Angle: TFixed): TMat3;
function Mat3RotateZ(Angle: TFixed): TMat3;
function RotateVec(const Rot: TVec3; const V: TVec3): TVec3;
procedure CameraLookAt(var Cam: TCamera3D; const Target: TVec3);
function WorldToCamera(const Cam: TCamera3D; const P: TVec3): TVec3;
function ProjectPoint(const Cam: TCamera3D; const P: TVec3; out SX, SY: Integer): Boolean;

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
  Result := V div FP_ONE;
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

constructor TCamera3D.Create;
begin
  Pos := Vec3(0, 0, 0);
  Rot := Vec3(0, 0, 0);
  Viewport := S3DRect(0, 0, 0, 0);
  Fov := 0;
end;

function S3DRect(X, Y, W, H: Integer): TWRect;
begin
  Result.X := X;
  Result.Y := Y;
  Result.W := W;
  Result.H := H;
end;

function Vec3(X, Y, Z: TFixed): TVec3; inline;
begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
end;

function Vec2(U, V: TFixed): TVec2; inline;
begin
  Result.U := U;
  Result.V := V;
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

function Vec3Min(const A, B: TVec3): TVec3; inline;
begin
  if A.X < B.X then Result.X := A.X else Result.X := B.X;
  if A.Y < B.Y then Result.Y := A.Y else Result.Y := B.Y;
  if A.Z < B.Z then Result.Z := A.Z else Result.Z := B.Z;
end;

function Vec3Max(const A, B: TVec3): TVec3; inline;
begin
  if A.X > B.X then Result.X := A.X else Result.X := B.X;
  if A.Y > B.Y then Result.Y := A.Y else Result.Y := B.Y;
  if A.Z > B.Z then Result.Z := A.Z else Result.Z := B.Z;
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

function Vec3Length(const V: TVec3): TFixed;
var
  dx, dy, dz: Double;
begin
  dx := V.X / FP_ONE;
  dy := V.Y / FP_ONE;
  dz := V.Z / FP_ONE;
  Result := FixedFromFloat(Sqrt((dx * dx) + (dy * dy) + (dz * dz)));
end;

function Vec3Normalize(const V: TVec3): TVec3;
var
  len: TFixed;
  invLen: TFixed;
begin
  len := Vec3Length(V);
  if len <= 0 then
    Exit(Vec3(0, 0, 0));
  invLen := FixedDiv(FP_ONE, len);
  Result := Vec3Scale(V, invLen);
end;

function AABBMake(const MinV, MaxV: TVec3): TAABB; inline;
begin
  Result.Min := MinV;
  Result.Max := MaxV;
end;

function AABBTranslate(const A: TAABB; const Offset: TVec3): TAABB; inline;
begin
  Result.Min := Vec3Add(A.Min, Offset);
  Result.Max := Vec3Add(A.Max, Offset);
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

function Mat3RotateX(Angle: TFixed): TMat3;
var
  c, s: TFixed;
  a: Double;
begin
  a := Angle / FP_ONE;
  c := FixedFromFloat(Cos(a));
  s := FixedFromFloat(Sin(a));

  Result := Mat3Identity;
  Result[1, 1] := c;
  Result[1, 2] := -s;
  Result[2, 1] := s;
  Result[2, 2] := c;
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

function Mat3RotateZ(Angle: TFixed): TMat3;
var
  c, s: TFixed;
  a: Double;
begin
  a := Angle / FP_ONE;
  c := FixedFromFloat(Cos(a));
  s := FixedFromFloat(Sin(a));

  Result := Mat3Identity;
  Result[0, 0] := c;
  Result[0, 1] := -s;
  Result[1, 0] := s;
  Result[1, 1] := c;
end;

function RotateVec(const Rot: TVec3; const V: TVec3): TVec3;
var
  mat: TMat3;
begin
  Result := V;
  if Rot.Y <> 0 then
  begin
    mat := Mat3RotateY(Rot.Y);
    Result := Mat3MulVec3(mat, Result);
  end;
  if Rot.X <> 0 then
  begin
    mat := Mat3RotateX(Rot.X);
    Result := Mat3MulVec3(mat, Result);
  end;
  if Rot.Z <> 0 then
  begin
    mat := Mat3RotateZ(Rot.Z);
    Result := Mat3MulVec3(mat, Result);
  end;
end;

procedure CameraLookAt(var Cam: TCamera3D; const Target: TVec3);
var
  dx, dy, dz: Double;
  dist: Double;
begin
  dx := (Target.X - Cam.Pos.X) / FP_ONE;
  dy := (Target.Y - Cam.Pos.Y) / FP_ONE;
  dz := (Target.Z - Cam.Pos.Z) / FP_ONE;

  if (dx = 0.0) and (dy = 0.0) and (dz = 0.0) then
    Exit;

  Cam.Rot.Y := FixedFromFloat(ArcTan2(dx, dz));
  dist := Sqrt((dx * dx) + (dz * dz));
  Cam.Rot.X := -FixedFromFloat(ArcTan2(dy, dist));
end;

function WorldToCamera(const Cam: TCamera3D; const P: TVec3): TVec3;
var
  rot: TMat3;
begin
  Result := Vec3Sub(P, Cam.Pos);
  if Cam.Rot.Y <> 0 then
  begin
    rot := Mat3RotateY(-Cam.Rot.Y);
    Result := Mat3MulVec3(rot, Result);
  end;
  if Cam.Rot.X <> 0 then
  begin
    rot := Mat3RotateX(-Cam.Rot.X);
    Result := Mat3MulVec3(rot, Result);
  end;
  if Cam.Rot.Z <> 0 then
  begin
    rot := Mat3RotateZ(-Cam.Rot.Z);
    Result := Mat3MulVec3(rot, Result);
  end;
end;

function ProjectPoint(const Cam: TCamera3D; const P: TVec3; out SX, SY: Integer): Boolean;
var
  rel    : TVec3;
  projX  : TFixed;
  projY  : TFixed;
  fov    : TFixed;
  centerX: Integer;
  centerY: Integer;
begin
  Result := False;
  if Cam = nil then
    Exit;

  if (Cam.Viewport.W <= 0) or (Cam.Viewport.H <= 0) then
    Exit;

  fov := Cam.Fov;
  if fov = 0 then
    fov := FixedFromInt(Cam.Viewport.W div 2);

  centerX := Cam.Viewport.X + (Cam.Viewport.W div 2);
  centerY := Cam.Viewport.Y + (Cam.Viewport.H div 2);

  rel := WorldToCamera(Cam, P);
  if rel.Z <= FP_ONE then
    Exit;

  projX := TFixed((Int64(rel.X) * Int64(fov)) div rel.Z);
  projY := TFixed((Int64(rel.Y) * Int64(fov)) div rel.Z);

  SX := centerX + FixedToInt(projX);
  SY := centerY - FixedToInt(projY);
  Result := True;
end;

end.
