unit S3DMesh;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  EngLog,
  SysUtils;

type
  PS3DMesh = ^TS3DMesh;

  TS3DEdge = record
    A, B: Word;
  end;

  TS3DFace = record
    V0, V1, V2: Word;
  end;

  TS3DEdgeFaces = record
    Count : Byte;
    Face0 : SmallInt;
    Face1 : SmallInt;
    Coplanar : Boolean;
  end;

  TS3DMesh = record
    Vertices : array of TVec3;
    Edges    : array of TS3DEdge;
    Faces    : array of TS3DFace;
    EdgeFaces: array of TS3DEdgeFaces;
    FaceNormals: array of TVec3;
    VertexNormals: array of TVec3;
    TexCoords: array of TVec2;
    FaceTex : array of Byte;
    FaceUVScale : array of TVec2;
    FaceUVOffset: array of TVec2;
    FaceUVRot   : array of TFixed;
    Color    : Byte;
    Radiance : TFixed;
    FaceRadiance: array of TFixed;
  end;

procedure S3DMeshInitCube(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
procedure S3DMeshInitCubeUV(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
procedure S3DMeshInitSphere(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
procedure S3DMeshBuildFaceNormals(var Mesh: TS3DMesh);
procedure S3DMeshBuildVertexNormals(var Mesh: TS3DMesh);
procedure S3DMeshBuildEdgeFaces(var Mesh: TS3DMesh);
procedure S3DMeshBounds(const Mesh: TS3DMesh; out Bounds: TAABB);

implementation

var
  CoplanarDebugLogged: Boolean = False;

procedure S3DMeshInitCube(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
var
  h: TFixed;
  i: Integer;
  u, v: TFixed;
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

  SetLength(Mesh.Faces, 12);
  Mesh.Faces[0].V0 := 4; Mesh.Faces[0].V1 := 5; Mesh.Faces[0].V2 := 6;
  Mesh.Faces[1].V0 := 4; Mesh.Faces[1].V1 := 6; Mesh.Faces[1].V2 := 7;
  Mesh.Faces[2].V0 := 0; Mesh.Faces[2].V1 := 2; Mesh.Faces[2].V2 := 1;
  Mesh.Faces[3].V0 := 0; Mesh.Faces[3].V1 := 3; Mesh.Faces[3].V2 := 2;
  Mesh.Faces[4].V0 := 0; Mesh.Faces[4].V1 := 7; Mesh.Faces[4].V2 := 3;
  Mesh.Faces[5].V0 := 0; Mesh.Faces[5].V1 := 4; Mesh.Faces[5].V2 := 7;
  Mesh.Faces[6].V0 := 1; Mesh.Faces[6].V1 := 2; Mesh.Faces[6].V2 := 6;
  Mesh.Faces[7].V0 := 1; Mesh.Faces[7].V1 := 6; Mesh.Faces[7].V2 := 5;
  Mesh.Faces[8].V0 := 3; Mesh.Faces[8].V1 := 6; Mesh.Faces[8].V2 := 2;
  Mesh.Faces[9].V0 := 3; Mesh.Faces[9].V1 := 7; Mesh.Faces[9].V2 := 6;
  Mesh.Faces[10].V0 := 0; Mesh.Faces[10].V1 := 1; Mesh.Faces[10].V2 := 5;
  Mesh.Faces[11].V0 := 0; Mesh.Faces[11].V1 := 5; Mesh.Faces[11].V2 := 4;

  Mesh.Color := Color;
  Mesh.Radiance := FP_ONE;
  SetLength(Mesh.FaceRadiance, 0);

  SetLength(Mesh.TexCoords, Length(Mesh.Vertices));
  for i := 0 to Length(Mesh.Vertices) - 1 do
  begin
    u := FixedDiv(Mesh.Vertices[i].X + h, Size);
    v := FixedDiv(Mesh.Vertices[i].Y + h, Size);
    Mesh.TexCoords[i] := Vec2(u, v);
  end;

  S3DMeshBuildFaceNormals(Mesh);
  S3DMeshBuildVertexNormals(Mesh);
  S3DMeshBuildEdgeFaces(Mesh);
end;

procedure S3DMeshInitCubeUV(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
var
  h: TFixed;
  base: Integer;
  u0, u1, v0, v1: TFixed;
  i: Integer;
  procedure SetVert(Index: Integer; X, Y, Z, U, V: TFixed);
  begin
    Mesh.Vertices[Index] := Vec3(X, Y, Z);
    Mesh.TexCoords[Index] := Vec2(U, V);
  end;
  procedure SetFace(Index: Integer; A, B, C: Word);
  begin
    Mesh.Faces[Index].V0 := A;
    Mesh.Faces[Index].V1 := B;
    Mesh.Faces[Index].V2 := C;
  end;
begin
  h := Size div 2;
  u0 := 0;
  v0 := 0;
  u1 := FP_ONE;
  v1 := FP_ONE;

  SetLength(Mesh.Vertices, 24);
  SetLength(Mesh.TexCoords, 24);
  SetLength(Mesh.Faces, 12);

  base := 0;
  { +Z front }
  SetVert(base + 0, -h, -h,  h, u0, v0);
  SetVert(base + 1,  h, -h,  h, u1, v0);
  SetVert(base + 2,  h,  h,  h, u1, v1);
  SetVert(base + 3, -h,  h,  h, u0, v1);
  SetFace(0, base + 0, base + 1, base + 2);
  SetFace(1, base + 0, base + 2, base + 3);

  base := 4;
  { -Z back }
  SetVert(base + 0,  h, -h, -h, u0, v0);
  SetVert(base + 1, -h, -h, -h, u1, v0);
  SetVert(base + 2, -h,  h, -h, u1, v1);
  SetVert(base + 3,  h,  h, -h, u0, v1);
  SetFace(2, base + 0, base + 1, base + 2);
  SetFace(3, base + 0, base + 2, base + 3);

  base := 8;
  { -X left }
  SetVert(base + 0, -h, -h, -h, u0, v0);
  SetVert(base + 1, -h, -h,  h, u1, v0);
  SetVert(base + 2, -h,  h,  h, u1, v1);
  SetVert(base + 3, -h,  h, -h, u0, v1);
  SetFace(4, base + 0, base + 1, base + 2);
  SetFace(5, base + 0, base + 2, base + 3);

  base := 12;
  { +X right }
  SetVert(base + 0,  h, -h,  h, u0, v0);
  SetVert(base + 1,  h, -h, -h, u1, v0);
  SetVert(base + 2,  h,  h, -h, u1, v1);
  SetVert(base + 3,  h,  h,  h, u0, v1);
  SetFace(6, base + 0, base + 1, base + 2);
  SetFace(7, base + 0, base + 2, base + 3);

  base := 16;
  { +Y top }
  SetVert(base + 0, -h,  h,  h, u0, v0);
  SetVert(base + 1,  h,  h,  h, u1, v0);
  SetVert(base + 2,  h,  h, -h, u1, v1);
  SetVert(base + 3, -h,  h, -h, u0, v1);
  SetFace(8, base + 0, base + 1, base + 2);
  SetFace(9, base + 0, base + 2, base + 3);

  base := 20;
  { -Y bottom }
  SetVert(base + 0, -h, -h, -h, u0, v0);
  SetVert(base + 1,  h, -h, -h, u1, v0);
  SetVert(base + 2,  h, -h,  h, u1, v1);
  SetVert(base + 3, -h, -h,  h, u0, v1);
  SetFace(10, base + 0, base + 1, base + 2);
  SetFace(11, base + 0, base + 2, base + 3);

  Mesh.Color := Color;
  Mesh.Radiance := FP_ONE;
  SetLength(Mesh.FaceRadiance, 0);
  SetLength(Mesh.FaceTex, Length(Mesh.Faces));
  SetLength(Mesh.FaceUVScale, Length(Mesh.Faces));
  SetLength(Mesh.FaceUVOffset, Length(Mesh.Faces));
  SetLength(Mesh.FaceUVRot, Length(Mesh.Faces));
  for i := 0 to Length(Mesh.Faces) - 1 do
  begin
    Mesh.FaceTex[i] := 0;
    Mesh.FaceUVScale[i] := Vec2(FP_ONE, FP_ONE);
    Mesh.FaceUVOffset[i] := Vec2(0, 0);
    Mesh.FaceUVRot[i] := 0;
  end;

  S3DMeshBuildFaceNormals(Mesh);
  S3DMeshBuildVertexNormals(Mesh);
  S3DMeshBuildEdgeFaces(Mesh);
end;

procedure S3DMeshInitSphere(var Mesh: TS3DMesh; Size: TFixed; Color: Byte);
var
  r: TFixed;
  i: Integer;
  u, v: TFixed;
begin
  r := Size div 2;

  SetLength(Mesh.Vertices, 6);
  Mesh.Vertices[0] := Vec3( 0,  0,  r); { front }
  Mesh.Vertices[1] := Vec3( 0,  0, -r); { back }
  Mesh.Vertices[2] := Vec3(-r,  0,  0); { left }
  Mesh.Vertices[3] := Vec3( r,  0,  0); { right }
  Mesh.Vertices[4] := Vec3( 0,  r,  0); { top }
  Mesh.Vertices[5] := Vec3( 0, -r,  0); { bottom }

  SetLength(Mesh.Faces, 8);
  Mesh.Faces[0].V0 := 0; Mesh.Faces[0].V1 := 3; Mesh.Faces[0].V2 := 4;
  Mesh.Faces[1].V0 := 0; Mesh.Faces[1].V1 := 4; Mesh.Faces[1].V2 := 2;
  Mesh.Faces[2].V0 := 0; Mesh.Faces[2].V1 := 2; Mesh.Faces[2].V2 := 5;
  Mesh.Faces[3].V0 := 0; Mesh.Faces[3].V1 := 5; Mesh.Faces[3].V2 := 3;
  Mesh.Faces[4].V0 := 1; Mesh.Faces[4].V1 := 4; Mesh.Faces[4].V2 := 3;
  Mesh.Faces[5].V0 := 1; Mesh.Faces[5].V1 := 2; Mesh.Faces[5].V2 := 4;
  Mesh.Faces[6].V0 := 1; Mesh.Faces[6].V1 := 5; Mesh.Faces[6].V2 := 2;
  Mesh.Faces[7].V0 := 1; Mesh.Faces[7].V1 := 3; Mesh.Faces[7].V2 := 5;

  Mesh.Color := Color;
  Mesh.Radiance := FP_ONE;
  SetLength(Mesh.FaceRadiance, 0);
  SetLength(Mesh.FaceTex, Length(Mesh.Faces));
  SetLength(Mesh.FaceUVScale, Length(Mesh.Faces));
  SetLength(Mesh.FaceUVOffset, Length(Mesh.Faces));
  SetLength(Mesh.FaceUVRot, Length(Mesh.Faces));
  for i := 0 to Length(Mesh.Faces) - 1 do
  begin
    Mesh.FaceTex[i] := 0;
    Mesh.FaceUVScale[i] := Vec2(FP_ONE, FP_ONE);
    Mesh.FaceUVOffset[i] := Vec2(0, 0);
    Mesh.FaceUVRot[i] := 0;
  end;

  SetLength(Mesh.TexCoords, Length(Mesh.Vertices));
  for i := 0 to Length(Mesh.Vertices) - 1 do
  begin
    u := FixedDiv(Mesh.Vertices[i].X + r, Size);
    v := FixedDiv(Mesh.Vertices[i].Y + r, Size);
    Mesh.TexCoords[i] := Vec2(u, v);
  end;

  S3DMeshBuildFaceNormals(Mesh);
  S3DMeshBuildVertexNormals(Mesh);
  S3DMeshBuildEdgeFaces(Mesh);
end;

procedure S3DMeshBounds(const Mesh: TS3DMesh; out Bounds: TAABB);
var
  i: Integer;
  v: TVec3;
  minV, maxV: TVec3;
begin
  if Length(Mesh.Vertices) = 0 then
  begin
    Bounds.Min := Vec3(0, 0, 0);
    Bounds.Max := Vec3(0, 0, 0);
    Exit;
  end;
  minV := Mesh.Vertices[0];
  maxV := Mesh.Vertices[0];
  for i := 1 to Length(Mesh.Vertices) - 1 do
  begin
    v := Mesh.Vertices[i];
    minV := Vec3Min(minV, v);
    maxV := Vec3Max(maxV, v);
  end;
  Bounds.Min := minV;
  Bounds.Max := maxV;
end;

procedure S3DMeshBuildFaceNormals(var Mesh: TS3DMesh);
const
  NORMAL_DIV = FP_ONE * 4;
var
  f: Integer;
  v0, v1, v2: TVec3;
  ab, ac: TVec3;
  nx, ny, nz: Int64;
begin
  SetLength(Mesh.FaceNormals, Length(Mesh.Faces));
  for f := 0 to Length(Mesh.Faces) - 1 do
  begin
    v0 := Mesh.Vertices[Mesh.Faces[f].V0];
    v1 := Mesh.Vertices[Mesh.Faces[f].V1];
    v2 := Mesh.Vertices[Mesh.Faces[f].V2];
    ab := Vec3Sub(v1, v0);
    ac := Vec3Sub(v2, v0);
    nx := (Int64(ab.Y) * Int64(ac.Z)) - (Int64(ab.Z) * Int64(ac.Y));
    ny := (Int64(ab.Z) * Int64(ac.X)) - (Int64(ab.X) * Int64(ac.Z));
    nz := (Int64(ab.X) * Int64(ac.Y)) - (Int64(ab.Y) * Int64(ac.X));
    if NORMAL_DIV <> 0 then
    begin
      nx := nx div NORMAL_DIV;
      ny := ny div NORMAL_DIV;
      nz := nz div NORMAL_DIV;
    end;
    Mesh.FaceNormals[f] := Vec3Normalize(Vec3(TFixed(nx), TFixed(ny), TFixed(nz)));
  end;
end;

procedure S3DMeshBuildVertexNormals(var Mesh: TS3DMesh);
var
  i, f: Integer;
  n: TVec3;
  vIdx: Integer;
begin
  if Length(Mesh.Vertices) = 0 then
  begin
    SetLength(Mesh.VertexNormals, 0);
    Exit;
  end;

  if Length(Mesh.FaceNormals) <> Length(Mesh.Faces) then
    S3DMeshBuildFaceNormals(Mesh);

  SetLength(Mesh.VertexNormals, Length(Mesh.Vertices));
  for i := 0 to Length(Mesh.VertexNormals) - 1 do
    Mesh.VertexNormals[i] := Vec3(0, 0, 0);

  for f := 0 to Length(Mesh.Faces) - 1 do
  begin
    n := Mesh.FaceNormals[f];
    vIdx := Mesh.Faces[f].V0;
    Mesh.VertexNormals[vIdx] := Vec3Add(Mesh.VertexNormals[vIdx], n);
    vIdx := Mesh.Faces[f].V1;
    Mesh.VertexNormals[vIdx] := Vec3Add(Mesh.VertexNormals[vIdx], n);
    vIdx := Mesh.Faces[f].V2;
    Mesh.VertexNormals[vIdx] := Vec3Add(Mesh.VertexNormals[vIdx], n);
  end;

  for i := 0 to Length(Mesh.VertexNormals) - 1 do
    Mesh.VertexNormals[i] := Vec3Normalize(Mesh.VertexNormals[i]);
end;

procedure S3DMeshBuildEdgeFaces(var Mesh: TS3DMesh);
var
  e, f: Integer;
  face: TS3DFace;
  n0, n1, cross: TVec3;
  v0: TVec3;
  v1: TVec3;
  v2: TVec3;
  dX, dY, dZ: Int64;
  dot0, dot1, dot2: Int64;
const
  PLANE_EPS_RAW = Int64(FP_ONE);

  function FindEdge(A, B: Word): Integer;
  var
    i: Integer;
  begin
    for i := 0 to Length(Mesh.Edges) - 1 do
      if (Mesh.Edges[i].A = A) and (Mesh.Edges[i].B = B) then
        Exit(i);
    Result := -1;
  end;

  function AddEdge(A, B: Word): Integer;
  var
    idx: Integer;
  begin
    idx := Length(Mesh.Edges);
    SetLength(Mesh.Edges, idx + 1);
    SetLength(Mesh.EdgeFaces, idx + 1);
    Mesh.Edges[idx].A := A;
    Mesh.Edges[idx].B := B;
    Mesh.EdgeFaces[idx].Count := 0;
    Mesh.EdgeFaces[idx].Face0 := -1;
    Mesh.EdgeFaces[idx].Face1 := -1;
    Mesh.EdgeFaces[idx].Coplanar := False;
    Result := idx;
  end;

  procedure EdgeFaceAdd(var EF: TS3DEdgeFaces; FaceIdx: Integer);
  begin
    if EF.Count = 0 then
    begin
      EF.Face0 := FaceIdx;
      EF.Face1 := -1;
      EF.Count := 1;
    end
    else if EF.Count = 1 then
    begin
      EF.Face1 := FaceIdx;
      EF.Count := 2;
    end;
  end;

  procedure AddFaceEdge(const F: TS3DFace; A, B: Word; FaceIdx: Integer);
  var
    idx: Integer;
    lo, hi: Word;
  begin
    if A < B then
    begin
      lo := A;
      hi := B;
    end
    else
    begin
      lo := B;
      hi := A;
    end;
    idx := FindEdge(lo, hi);
    if idx < 0 then
      idx := AddEdge(lo, hi);
    EdgeFaceAdd(Mesh.EdgeFaces[idx], FaceIdx);
  end;
begin
  if Length(Mesh.FaceNormals) <> Length(Mesh.Faces) then
    S3DMeshBuildFaceNormals(Mesh);

  SetLength(Mesh.Edges, 0);
  SetLength(Mesh.EdgeFaces, 0);

  if Length(Mesh.Faces) = 0 then
    Exit;

  for f := 0 to Length(Mesh.Faces) - 1 do
  begin
    face := Mesh.Faces[f];
    AddFaceEdge(face, face.V0, face.V1, f);
    AddFaceEdge(face, face.V1, face.V2, f);
    AddFaceEdge(face, face.V2, face.V0, f);
  end;

  for e := 0 to Length(Mesh.EdgeFaces) - 1 do
  begin
    if Mesh.EdgeFaces[e].Count <> 2 then
      Continue;
    n0 := Mesh.FaceNormals[Mesh.EdgeFaces[e].Face0];
    v0 := Mesh.Vertices[Mesh.Faces[Mesh.EdgeFaces[e].Face0].V0];
    v1 := Mesh.Vertices[Mesh.Faces[Mesh.EdgeFaces[e].Face1].V0];
    v2 := Mesh.Vertices[Mesh.Faces[Mesh.EdgeFaces[e].Face1].V1];
    dX := Int64(v1.X) - Int64(v0.X);
    dY := Int64(v1.Y) - Int64(v0.Y);
    dZ := Int64(v1.Z) - Int64(v0.Z);
    dot0 := (Int64(n0.X) * dX) + (Int64(n0.Y) * dY) + (Int64(n0.Z) * dZ);
    dX := Int64(v2.X) - Int64(v0.X);
    dY := Int64(v2.Y) - Int64(v0.Y);
    dZ := Int64(v2.Z) - Int64(v0.Z);
    dot1 := (Int64(n0.X) * dX) + (Int64(n0.Y) * dY) + (Int64(n0.Z) * dZ);
    v1 := Mesh.Vertices[Mesh.Faces[Mesh.EdgeFaces[e].Face1].V2];
    dX := Int64(v1.X) - Int64(v0.X);
    dY := Int64(v1.Y) - Int64(v0.Y);
    dZ := Int64(v1.Z) - Int64(v0.Z);
    dot2 := (Int64(n0.X) * dX) + (Int64(n0.Y) * dY) + (Int64(n0.Z) * dZ);
    if not CoplanarDebugLogged then
    begin
      LogMsg('S3DMesh: edge=' + IntToStr(e) +
        ' f0=' + IntToStr(Mesh.EdgeFaces[e].Face0) +
        ' f1=' + IntToStr(Mesh.EdgeFaces[e].Face1) +
        ' n0=(' + IntToStr(FixedToInt(n0.X)) + ',' +
        IntToStr(FixedToInt(n0.Y)) + ',' +
        IntToStr(FixedToInt(n0.Z)) + ')' +
        ' dots=' + IntToStr(dot0) + ',' + IntToStr(dot1) + ',' +
        IntToStr(dot2) + ' eps=' + IntToStr(PLANE_EPS_RAW));
      CoplanarDebugLogged := True;
    end;
    if (Abs(dot0) <= PLANE_EPS_RAW) and
       (Abs(dot1) <= PLANE_EPS_RAW) and
       (Abs(dot2) <= PLANE_EPS_RAW) then
      Mesh.EdgeFaces[e].Coplanar := True;
  end;
end;

end.
