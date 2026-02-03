# 3D World + Collision

**Unit:** `src/engine/core/s3dworld.pas`

## Core types

```pascal
type
  TS3DCollisionProc = procedure(SelfIndex, OtherIndex: Integer; const Point: TVec3);

  TS3DCollisionHit = record
    Other : Integer;
    Point : TVec3;
  end;

  TS3DObject = record
    Pos         : TVec3;
    Rot         : TVec3;
    Mesh        : PS3DMesh;
    CollMesh    : PS3DMesh;
    Collidable  : Boolean;
    Colliding   : Boolean;
    Collisions  : array of TS3DCollisionHit;
    OnCollide   : TS3DCollisionProc;
    BoundsLocal : TAABB;
    BoundsValid : Boolean;
  end;
```

### Notes
- `Mesh` is the render mesh.
- `CollMesh` defaults to `Mesh` unless explicitly set.
- `Collisions` holds all overlaps detected in the last move.

## TS3DWorld API

```pascal
procedure Clear;
procedure ClearLights;
function AddLight(const Light: TS3DLight): Integer;
function AddAmbientLight(Intensity: TFixed): Integer;
function AddDirectionalLight(Intensity: TFixed; const Dir: TVec3): Integer;
function AddPointLight(Intensity: TFixed; const Pos: TVec3; Range: TFixed): Integer;
function LightCount: Integer;
function GetLight(Index: Integer): TS3DLight;

procedure InitObject(var Obj: TS3DObject; Mesh: PS3DMesh);
procedure SetCollisionMesh(var Obj: TS3DObject; Mesh: PS3DMesh);
function AddObject(const Obj: TS3DObject): Integer;
function Count: Integer;
function GetObject(Index: Integer): TS3DObject;
procedure SetObject(Index: Integer; const Obj: TS3DObject);
procedure SetPosition(Index: Integer; const Pos: TVec3);
function MoveTo(Index: Integer; const NewPos: TVec3): Boolean;
```

### Descriptions
- **InitObject**: Initializes fields for a new object (mesh + collision defaults).
- **SetCollisionMesh**: Supply a custom collision mesh.
- **AddObject / Count / GetObject / SetObject**: Manage objects in the world.
- **SetPosition**: Teleport object without collision checks.
- **MoveTo**: Swept AABB collision check between old and new positions.
  - Returns `True` if no collision was detected.
  - Updates `Colliding` and `Collisions` for all objects.

## Movement helpers

**Unit:** `src/engine/core/s3dact.pas`

```pascal
procedure S3DMoveLeft(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveRight(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveForward(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveBack(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveUp(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveDown(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveTo(var World: TS3DWorld; Index: Integer; const Pos: TVec3);
procedure S3DSetPosition(var World: TS3DWorld; Index: Integer; const Pos: TVec3);
```

### Notes
- Movement uses object orientation for directional axes.
- `S3DMoveTo` calls the world collision logic.
