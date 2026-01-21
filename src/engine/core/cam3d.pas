unit Cam3D;

{$MODE OBJFPC}

interface

uses
  Math3D,
  World3D,
  WireBat,
  WireMesh;

type
  TCamera3D = class
  public
    Pos      : TVec3;
    Rot      : TVec3;
    Viewport : TWRect;
    Fov      : TFixed;

    constructor Create;
    procedure BuildBatch(const World: TWorld3D; var Batch: TWireBatch);
  end;

implementation

constructor TCamera3D.Create;
begin
  Pos := Vec3(0, 0, 0);
  Rot := Vec3(0, 0, 0);
  Viewport := WireRect(0, 0, 0, 0);
  Fov := 0;
end;

procedure TCamera3D.BuildBatch(const World: TWorld3D; var Batch: TWireBatch);
var
  i, e  : Integer;
  obj   : TWorldObject;
  mesh  : PWireMesh;
  rotY  : TMat3;
  v0, v1: TVec3;
  p0, p1: TVec3;
  sx1, sy1, sx2, sy2: Integer;
  centerX, centerY: Integer;

  function ProjectPoint(const P: TVec3; out SX, SY: Integer): Boolean;
  var
    rel    : TVec3;
    projX  : TFixed;
    projY  : TFixed;
  begin
    rel := Vec3Sub(P, Pos);
    if rel.Z <= FP_ONE then
      Exit(False);

    projX := FixedDiv(FixedMul(rel.X, Fov), rel.Z);
    projY := FixedDiv(FixedMul(rel.Y, Fov), rel.Z);

    SX := centerX + FixedToInt(projX);
    SY := centerY - FixedToInt(projY);
    Result := True;
  end;

begin
  Batch.View := Viewport;
  WireBatchClear(Batch);

  if (Viewport.W <= 0) or (Viewport.H <= 0) then
    Exit;

  if Fov = 0 then
    Fov := FixedFromInt(Viewport.W div 2);

  centerX := Viewport.X + (Viewport.W div 2);
  centerY := Viewport.Y + (Viewport.H div 2);

  for i := 0 to World.Count - 1 do
  begin
    obj := World.GetObject(i);
    mesh := obj.Mesh;
    if mesh = nil then
      Continue;

    rotY := Mat3RotateY(obj.Rot.Y);

    for e := 0 to Length(mesh^.Edges) - 1 do
    begin
      v0 := mesh^.Vertices[mesh^.Edges[e].A];
      v1 := mesh^.Vertices[mesh^.Edges[e].B];

      v0 := Mat3MulVec3(rotY, v0);
      v1 := Mat3MulVec3(rotY, v1);

      p0 := Vec3Add(v0, obj.Pos);
      p1 := Vec3Add(v1, obj.Pos);

      if ProjectPoint(p0, sx1, sy1) and ProjectPoint(p1, sx2, sy2) then
        WireBatchAddLine(Batch, sx1, sy1, sx2, sy2, mesh^.Color);
    end;
  end;
end;

end.
