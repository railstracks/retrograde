unit WireMesh;

{$MODE OBJFPC}

interface

uses
  Math3D;

type
  PWireMesh = ^TWireMesh;

  TWireEdge = record
    A, B: Word;
  end;

  TWireMesh = record
    Vertices : array of TVec3;
    Edges    : array of TWireEdge;
    Color    : Byte;
  end;

procedure WireMeshInitCube(var Mesh: TWireMesh; Size: TFixed; Color: Byte);

implementation

procedure WireMeshInitCube(var Mesh: TWireMesh; Size: TFixed; Color: Byte);
var
  h: TFixed;
begin
  h := Size div 2;

  SetLength(Mesh.Vertices, 8);
  Mesh.Vertices[0] := Vec3(-h, -h, -h);
  Mesh.Vertices[1] := Vec3( h, -h, -h);
  Mesh.Vertices[2] := Vec3( h,  h, -h);
  Mesh.Vertices[3] := Vec3(-h,  h, -h);
  Mesh.Vertices[4] := Vec3(-h, -h,  h);
  Mesh.Vertices[5] := Vec3( h, -h,  h);
  Mesh.Vertices[6] := Vec3( h,  h,  h);
  Mesh.Vertices[7] := Vec3(-h,  h,  h);

  SetLength(Mesh.Edges, 12);
  Mesh.Edges[0].A := 0; Mesh.Edges[0].B := 1;
  Mesh.Edges[1].A := 1; Mesh.Edges[1].B := 2;
  Mesh.Edges[2].A := 2; Mesh.Edges[2].B := 3;
  Mesh.Edges[3].A := 3; Mesh.Edges[3].B := 0;
  Mesh.Edges[4].A := 4; Mesh.Edges[4].B := 5;
  Mesh.Edges[5].A := 5; Mesh.Edges[5].B := 6;
  Mesh.Edges[6].A := 6; Mesh.Edges[6].B := 7;
  Mesh.Edges[7].A := 7; Mesh.Edges[7].B := 4;
  Mesh.Edges[8].A := 0; Mesh.Edges[8].B := 4;
  Mesh.Edges[9].A := 1; Mesh.Edges[9].B := 5;
  Mesh.Edges[10].A := 2; Mesh.Edges[10].B := 6;
  Mesh.Edges[11].A := 3; Mesh.Edges[11].B := 7;

  Mesh.Color := Color;
end;

end.
