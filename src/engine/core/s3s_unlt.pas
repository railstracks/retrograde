unit S3S_Unlt;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DWorld,
  S3DMesh,
  S3Shade;

function S3DShadeUnlit(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): Byte;

implementation

function S3DShadeUnlit(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): Byte;
var
  mesh: PS3DMesh;
begin
  mesh := Obj.Mesh;
  if mesh = nil then
    Exit(0);
  Result := mesh^.Color;
end;

end.
