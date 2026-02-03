unit S3DWorld;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DMesh;

type
  TS3DLightType = (ltAmbient, ltDirectional, ltPoint, ltSpot);

  TS3DLight = record
    Kind      : TS3DLightType;
    Intensity : TFixed;
    Dir       : TVec3;
    Pos       : TVec3;
    Range     : TFixed;
    InnerCos  : TFixed;
    OuterCos  : TFixed;
  end;

  TS3DCollisionHit = record
    Other : Integer;
    Point : TVec3;
  end;

  TS3DCollisionProc = procedure(SelfIndex, OtherIndex: Integer; const Point: TVec3);

  TS3DObject = record
    Pos  : TVec3;
    Rot  : TVec3;
    Mesh : PS3DMesh;
    CollMesh    : PS3DMesh;
    Collidable  : Boolean;
    Colliding   : Boolean;
    Collisions  : array of TS3DCollisionHit;
    OnCollide   : TS3DCollisionProc;
    BoundsLocal : TAABB;
    BoundsValid : Boolean;
  end;

  TS3DWorld = class
  private
    FObjects: array of TS3DObject;
    FLights : array of TS3DLight;
    procedure EnsureBounds(var Obj: TS3DObject);
    function ObjectAABB(const Obj: TS3DObject; const AtPos: TVec3): TAABB;
    procedure ClearCollisionsAll;
  public
    procedure Clear;
    procedure ClearLights;
    function AddLight(const Light: TS3DLight): Integer;
    function AddAmbientLight(Intensity: TFixed): Integer;
    function AddDirectionalLight(Intensity: TFixed; const Dir: TVec3): Integer;
    function AddPointLight(Intensity: TFixed; const Pos: TVec3; Range: TFixed): Integer;
    function AddSpotLight(
      Intensity: TFixed;
      const Pos, Dir: TVec3;
      Range: TFixed;
      InnerCos, OuterCos: TFixed
    ): Integer;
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
  end;

implementation

function ClampFixed(Value: TFixed): TFixed;
begin
  if Value < 0 then
    Exit(0);
  if Value > FP_ONE then
    Exit(FP_ONE);
  Result := Value;
end;

procedure TS3DWorld.EnsureBounds(var Obj: TS3DObject);
var
  src: PS3DMesh;
begin
  if Obj.BoundsValid then
    Exit;
  if Obj.CollMesh <> nil then
    src := Obj.CollMesh
  else
    src := Obj.Mesh;
  if src = nil then
  begin
    Obj.BoundsLocal := AABBMake(Vec3(0, 0, 0), Vec3(0, 0, 0));
    Obj.BoundsValid := True;
    Exit;
  end;
  S3DMeshBounds(src^, Obj.BoundsLocal);
  Obj.BoundsValid := True;
end;

function TS3DWorld.ObjectAABB(const Obj: TS3DObject; const AtPos: TVec3): TAABB;
begin
  Result := AABBTranslate(Obj.BoundsLocal, AtPos);
end;

procedure TS3DWorld.ClearCollisionsAll;
var
  i: Integer;
begin
  for i := 0 to Length(FObjects) - 1 do
  begin
    FObjects[i].Colliding := False;
    SetLength(FObjects[i].Collisions, 0);
  end;
end;

procedure TS3DWorld.Clear;
begin
  SetLength(FObjects, 0);
  SetLength(FLights, 0);
end;

procedure TS3DWorld.ClearLights;
begin
  SetLength(FLights, 0);
end;

function TS3DWorld.AddLight(const Light: TS3DLight): Integer;
var
  tmp: TS3DLight;
  tmpCos: TFixed;
begin
  tmp := Light;
  tmp.Intensity := ClampFixed(tmp.Intensity);
  if (tmp.Kind = ltDirectional) or (tmp.Kind = ltSpot) then
    tmp.Dir := Vec3Normalize(tmp.Dir);
  if tmp.Range < 0 then
    tmp.Range := 0;
  if tmp.Kind = ltSpot then
  begin
    tmp.InnerCos := ClampFixed(tmp.InnerCos);
    tmp.OuterCos := ClampFixed(tmp.OuterCos);
    if tmp.InnerCos < tmp.OuterCos then
    begin
      tmpCos := tmp.InnerCos;
      tmp.InnerCos := tmp.OuterCos;
      tmp.OuterCos := tmpCos;
    end;
  end;
  Result := Length(FLights);
  SetLength(FLights, Result + 1);
  FLights[Result] := tmp;
end;

function TS3DWorld.AddAmbientLight(Intensity: TFixed): Integer;
var
  light: TS3DLight;
begin
  light.Kind := ltAmbient;
  light.Intensity := Intensity;
  light.Dir := Vec3(0, 0, 0);
  light.Pos := Vec3(0, 0, 0);
  light.Range := 0;
  light.InnerCos := 0;
  light.OuterCos := 0;
  Result := AddLight(light);
end;

function TS3DWorld.AddDirectionalLight(Intensity: TFixed; const Dir: TVec3): Integer;
var
  light: TS3DLight;
begin
  light.Kind := ltDirectional;
  light.Intensity := Intensity;
  light.Dir := Dir;
  light.Pos := Vec3(0, 0, 0);
  light.Range := 0;
  light.InnerCos := 0;
  light.OuterCos := 0;
  Result := AddLight(light);
end;

function TS3DWorld.AddPointLight(Intensity: TFixed; const Pos: TVec3; Range: TFixed): Integer;
var
  light: TS3DLight;
begin
  light.Kind := ltPoint;
  light.Intensity := Intensity;
  light.Dir := Vec3(0, 0, 0);
  light.Pos := Pos;
  light.Range := Range;
  light.InnerCos := 0;
  light.OuterCos := 0;
  Result := AddLight(light);
end;

function TS3DWorld.AddSpotLight(
  Intensity: TFixed;
  const Pos, Dir: TVec3;
  Range: TFixed;
  InnerCos, OuterCos: TFixed
): Integer;
var
  light: TS3DLight;
begin
  light.Kind := ltSpot;
  light.Intensity := Intensity;
  light.Dir := Dir;
  light.Pos := Pos;
  light.Range := Range;
  light.InnerCos := InnerCos;
  light.OuterCos := OuterCos;
  Result := AddLight(light);
end;

function TS3DWorld.LightCount: Integer;
begin
  Result := Length(FLights);
end;

function TS3DWorld.GetLight(Index: Integer): TS3DLight;
begin
  if (Index < 0) or (Index >= Length(FLights)) then
  begin
    FillChar(Result, SizeOf(Result), 0);
    Exit;
  end;
  Result := FLights[Index];
end;

procedure TS3DWorld.InitObject(var Obj: TS3DObject; Mesh: PS3DMesh);
begin
  Obj.Pos := Vec3(0, 0, 0);
  Obj.Rot := Vec3(0, 0, 0);
  Obj.Mesh := Mesh;
  Obj.CollMesh := Mesh;
  Obj.Collidable := True;
  Obj.Colliding := False;
  SetLength(Obj.Collisions, 0);
  Obj.OnCollide := nil;
  Obj.BoundsValid := False;
  Obj.BoundsLocal := AABBMake(Vec3(0, 0, 0), Vec3(0, 0, 0));
end;

procedure TS3DWorld.SetCollisionMesh(var Obj: TS3DObject; Mesh: PS3DMesh);
begin
  Obj.CollMesh := Mesh;
  Obj.BoundsValid := False;
end;

function TS3DWorld.AddObject(const Obj: TS3DObject): Integer;
begin
  Result := Length(FObjects);
  SetLength(FObjects, Result + 1);
  FObjects[Result] := Obj;
end;

function TS3DWorld.Count: Integer;
begin
  Result := Length(FObjects);
end;

function TS3DWorld.GetObject(Index: Integer): TS3DObject;
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
  begin
    FillChar(Result, SizeOf(Result), 0);
    Exit;
  end;
  Result := FObjects[Index];
end;

procedure TS3DWorld.SetObject(Index: Integer; const Obj: TS3DObject);
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
    Exit;
  FObjects[Index] := Obj;
end;

procedure TS3DWorld.SetPosition(Index: Integer; const Pos: TVec3);
begin
  if (Index < 0) or (Index >= Length(FObjects)) then
    Exit;
  FObjects[Index].Pos := Pos;
end;

function TS3DWorld.MoveTo(Index: Integer; const NewPos: TVec3): Boolean;
var
  obj: TS3DObject;
  other: TS3DObject;
  i: Integer;
  oldAABB: TAABB;
  newAABB: TAABB;
  sweep: TAABB;
  otherAABB: TAABB;
  overlapMin: TVec3;
  overlapMax: TVec3;
  hitPoint: TVec3;
  collided: Boolean;
begin
  Result := False;
  if (Index < 0) or (Index >= Length(FObjects)) then
    Exit;

  ClearCollisionsAll;

  obj := FObjects[Index];
  if not obj.Collidable then
  begin
    obj.Pos := NewPos;
    FObjects[Index] := obj;
    Exit;
  end;

  EnsureBounds(obj);
  oldAABB := ObjectAABB(obj, obj.Pos);
  newAABB := ObjectAABB(obj, NewPos);
  sweep.Min := Vec3Min(oldAABB.Min, newAABB.Min);
  sweep.Max := Vec3Max(oldAABB.Max, newAABB.Max);

  collided := False;
  for i := 0 to Length(FObjects) - 1 do
  begin
    if i = Index then
      Continue;
    other := FObjects[i];
    if not other.Collidable then
      Continue;
    EnsureBounds(other);
    otherAABB := ObjectAABB(other, other.Pos);

    if (sweep.Max.X < otherAABB.Min.X) or (sweep.Min.X > otherAABB.Max.X) or
       (sweep.Max.Y < otherAABB.Min.Y) or (sweep.Min.Y > otherAABB.Max.Y) or
       (sweep.Max.Z < otherAABB.Min.Z) or (sweep.Min.Z > otherAABB.Max.Z) then
      Continue;

    if (newAABB.Max.X < otherAABB.Min.X) or (newAABB.Min.X > otherAABB.Max.X) or
       (newAABB.Max.Y < otherAABB.Min.Y) or (newAABB.Min.Y > otherAABB.Max.Y) or
       (newAABB.Max.Z < otherAABB.Min.Z) or (newAABB.Min.Z > otherAABB.Max.Z) then
      Continue;

    overlapMin := Vec3Max(newAABB.Min, otherAABB.Min);
    overlapMax := Vec3Min(newAABB.Max, otherAABB.Max);
    hitPoint := Vec3(
      (overlapMin.X + overlapMax.X) div 2,
      (overlapMin.Y + overlapMax.Y) div 2,
      (overlapMin.Z + overlapMax.Z) div 2
    );

    collided := True;
    SetLength(obj.Collisions, Length(obj.Collisions) + 1);
    obj.Collisions[Length(obj.Collisions) - 1].Other := i;
    obj.Collisions[Length(obj.Collisions) - 1].Point := hitPoint;
    obj.Colliding := True;
    if Assigned(obj.OnCollide) then
      obj.OnCollide(Index, i, hitPoint);

    SetLength(other.Collisions, Length(other.Collisions) + 1);
    other.Collisions[Length(other.Collisions) - 1].Other := Index;
    other.Collisions[Length(other.Collisions) - 1].Point := hitPoint;
    other.Colliding := True;
    if Assigned(other.OnCollide) then
      other.OnCollide(i, Index, hitPoint);

    FObjects[i] := other;
  end;

  obj.Pos := NewPos;
  FObjects[Index] := obj;
  Result := collided;
end;

end.
