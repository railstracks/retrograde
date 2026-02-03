unit S3DAct;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DWorld;

procedure S3DMoveLeft(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveRight(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveForward(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveBack(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveUp(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveDown(var World: TS3DWorld; Index: Integer; Dist: TFixed);
procedure S3DMoveTo(var World: TS3DWorld; Index: Integer; const Pos: TVec3);
procedure S3DSetPosition(var World: TS3DWorld; Index: Integer; const Pos: TVec3);

implementation

procedure MoveAxis(var World: TS3DWorld; Index: Integer; const Axis: TVec3; Dist: TFixed);
var
  obj: TS3DObject;
  dir: TVec3;
  delta: TVec3;
begin
  obj := World.GetObject(Index);
  dir := RotateVec(obj.Rot, Axis);
  delta := Vec3Scale(dir, Dist);
  World.MoveTo(Index, Vec3Add(obj.Pos, delta));
end;

procedure S3DMoveLeft(var World: TS3DWorld; Index: Integer; Dist: TFixed);
begin
  MoveAxis(World, Index, Vec3(FP_ONE, 0, 0), -Dist);
end;

procedure S3DMoveRight(var World: TS3DWorld; Index: Integer; Dist: TFixed);
begin
  MoveAxis(World, Index, Vec3(FP_ONE, 0, 0), Dist);
end;

procedure S3DMoveForward(var World: TS3DWorld; Index: Integer; Dist: TFixed);
begin
  MoveAxis(World, Index, Vec3(0, 0, FP_ONE), Dist);
end;

procedure S3DMoveBack(var World: TS3DWorld; Index: Integer; Dist: TFixed);
begin
  MoveAxis(World, Index, Vec3(0, 0, FP_ONE), -Dist);
end;

procedure S3DMoveUp(var World: TS3DWorld; Index: Integer; Dist: TFixed);
begin
  MoveAxis(World, Index, Vec3(0, FP_ONE, 0), Dist);
end;

procedure S3DMoveDown(var World: TS3DWorld; Index: Integer; Dist: TFixed);
begin
  MoveAxis(World, Index, Vec3(0, FP_ONE, 0), -Dist);
end;

procedure S3DMoveTo(var World: TS3DWorld; Index: Integer; const Pos: TVec3);
begin
  World.MoveTo(Index, Pos);
end;

procedure S3DSetPosition(var World: TS3DWorld; Index: Integer; const Pos: TVec3);
begin
  World.SetPosition(Index, Pos);
end;

end.
