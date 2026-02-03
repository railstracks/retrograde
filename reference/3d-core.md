# 3D Core (Math + Camera)

**Unit:** `src/engine/core/s3dcore.pas`

## Fixed-point basics

```pascal
const
  FP_SHIFT = 16;
  FP_ONE   = 1 shl FP_SHIFT;

type
  TFixed = LongInt;
```

- Fixed-point values are Q16.16.
- Use `FixedFromInt` / `FixedFromFloat` to convert.

```pascal
function FixedFromInt(V: LongInt): TFixed;
function FixedFromFloat(V: Double): TFixed;
function FixedToInt(V: TFixed): LongInt;
function FixedMul(A, B: TFixed): TFixed;
function FixedDiv(A, B: TFixed): TFixed;
```

## Vector and AABB

```pascal
type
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

function Vec3(X, Y, Z: TFixed): TVec3;
function Vec2(U, V: TFixed): TVec2;
function Vec3Add(const A, B: TVec3): TVec3;
function Vec3Sub(const A, B: TVec3): TVec3;
function Vec3Scale(const V: TVec3; S: TFixed): TVec3;
function Vec3Min(const A, B: TVec3): TVec3;
function Vec3Max(const A, B: TVec3): TVec3;
function Vec3Dot(const A, B: TVec3): TFixed;
function Vec3Cross(const A, B: TVec3): TVec3;
function Vec3Length(const V: TVec3): TFixed;
function Vec3Normalize(const V: TVec3): TVec3;

function AABBMake(const MinV, MaxV: TVec3): TAABB;
function AABBTranslate(const A: TAABB; const Offset: TVec3): TAABB;
```

## Matrices

```pascal
type
  TMat3 = array[0..2, 0..2] of TFixed;
  TMat4 = array[0..3, 0..3] of TFixed;

function Mat3Identity: TMat3;
function Mat4Identity: TMat4;
function Mat3MulVec3(const M: TMat3; const V: TVec3): TVec3;
function Mat3RotateX(Angle: TFixed): TMat3;
function Mat3RotateY(Angle: TFixed): TMat3;
function Mat3RotateZ(Angle: TFixed): TMat3;
function RotateVec(const Rot: TVec3; const V: TVec3): TVec3;
```

## Camera + projection

```pascal
type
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

function S3DRect(X, Y, W, H: Integer): TWRect;
procedure CameraLookAt(var Cam: TCamera3D; const Target: TVec3);
function WorldToCamera(const Cam: TCamera3D; const P: TVec3): TVec3;
function ProjectPoint(const Cam: TCamera3D; const P: TVec3; out SX, SY: Integer): Boolean;
```

### Notes
- `ProjectPoint` returns `False` when the point is behind the camera or outside projection bounds.
- `Cam.Fov = 0` defaults to half viewport width inside the solid batcher.
