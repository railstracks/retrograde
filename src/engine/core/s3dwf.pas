unit S3DWF;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DWorld,
  S3DBat,
  S3DMesh,
  S3DRas;

type
  TS3DWireStats = record
    FaceCount        : Integer;
    FaceFrontCount   : Integer;
    EdgeCount        : Integer;
    EdgeCoplanarCount: Integer;
    EdgeSkippedAdj   : Integer;
    EdgeProjected    : Integer;
    EdgeSkippedProj  : Integer;
  end;

procedure BuildWireBatch(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  var Batch: TS3DLineZBatch;
  var Stats: TS3DWireStats
);
procedure BuildWireDepth(const Cam: TCamera3D; const World: TS3DWorld; var ZB: TS3DZBuffer);

implementation

type
  TVec3Array = array of TVec3;
  TBoolArray = array of Boolean;
  TIntArray = array of Integer;

var
  CacheVerts    : TVec3Array;
  CacheCamVerts : TVec3Array;
  CacheFaceFront: TBoolArray;
  CacheProjX    : TIntArray;
  CacheProjY    : TIntArray;
  CacheProjOk   : TBoolArray;
  DepthVerts    : TVec3Array;
  DepthCamVerts : TVec3Array;

procedure EnsureVec3Len(var Arr: TVec3Array; Needed: Integer);
begin
  if Length(Arr) <> Needed then
    SetLength(Arr, Needed);
end;

procedure EnsureBoolLen(var Arr: TBoolArray; Needed: Integer);
begin
  if Length(Arr) <> Needed then
    SetLength(Arr, Needed);
end;

procedure EnsureIntLen(var Arr: TIntArray; Needed: Integer);
begin
  if Length(Arr) <> Needed then
    SetLength(Arr, Needed);
end;

procedure BuildWireBatch(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  var Batch: TS3DLineZBatch;
  var Stats: TS3DWireStats
);
var
  i, e  : Integer;
  obj      : TS3DObject;
  mesh     : PS3DMesh;
  rotY     : TMat3;
  v0   : TVec3;
  p0, p1   : TVec3;
  sx1, sy1, sx2, sy2: Integer;
  z1, z2: TFixed;
  hasAdj  : Boolean;
  ef      : TS3DEdgeFaces;
  drawEdge: Boolean;
  nX64, nY64, nZ64: Int64;
  cX64, cY64, cZ64: Int64;
  dot64: Int64;
  minX, maxX: TFixed;
  minY, maxY: TFixed;
  maxZ: TFixed;
  fov: TFixed;
  halfW, halfH: TFixed;
  centerX, centerY: Integer;
  boundX, boundY: Int64;
  nCam: TVec3;
  projX, projY: TFixed;
  camV: TVec3;

  function RotateToCameraVec(const Cam: TCamera3D; const V: TVec3): TVec3;
  var
    rot: TMat3;
    tmp: TVec3;
  begin
    tmp := V;
    if Cam.Rot.Y <> 0 then
    begin
      rot := Mat3RotateY(-Cam.Rot.Y);
      tmp := Mat3MulVec3(rot, tmp);
    end;
    if Cam.Rot.X <> 0 then
    begin
      rot := Mat3RotateX(-Cam.Rot.X);
      tmp := Mat3MulVec3(rot, tmp);
    end;
    if Cam.Rot.Z <> 0 then
    begin
      rot := Mat3RotateZ(-Cam.Rot.Z);
      tmp := Mat3MulVec3(rot, tmp);
    end;
    Result := tmp;
  end;
begin
  FillChar(Stats, SizeOf(Stats), 0);
  if (Cam = nil) then
    Exit;

  Batch.View := Cam.Viewport;
  S3DLineZBatchClear(Batch);

  if (Cam.Viewport.W <= 0) or (Cam.Viewport.H <= 0) then
    Exit;

  for i := 0 to World.Count - 1 do
  begin
    obj := World.GetObject(i);
    mesh := obj.Mesh;
    if mesh = nil then
      Continue;
    if Length(mesh^.FaceNormals) <> Length(mesh^.Faces) then
      S3DMeshBuildFaceNormals(mesh^);

    rotY := Mat3RotateY(obj.Rot.Y);
    fov := Cam.Fov;
    if fov = 0 then
      fov := FixedFromInt(Cam.Viewport.W div 2);
    centerX := Cam.Viewport.X + (Cam.Viewport.W div 2);
    centerY := Cam.Viewport.Y + (Cam.Viewport.H div 2);

    EnsureVec3Len(CacheVerts, Length(mesh^.Vertices));
    EnsureVec3Len(CacheCamVerts, Length(mesh^.Vertices));
    EnsureBoolLen(CacheFaceFront, Length(mesh^.Faces));
    EnsureIntLen(CacheProjX, Length(mesh^.Vertices));
    EnsureIntLen(CacheProjY, Length(mesh^.Vertices));
    EnsureBoolLen(CacheProjOk, Length(mesh^.Vertices));
    for e := 0 to Length(mesh^.Vertices) - 1 do
    begin
      v0 := Mat3MulVec3(rotY, mesh^.Vertices[e]);
      v0 := Vec3Add(v0, obj.Pos);
      CacheVerts[e] := v0;
      camV := WorldToCamera(Cam, v0);
      CacheCamVerts[e] := camV;
      if e = 0 then
      begin
        minX := camV.X;
        maxX := camV.X;
        minY := camV.Y;
        maxY := camV.Y;
        maxZ := camV.Z;
      end
      else
      begin
        if camV.X < minX then minX := camV.X;
        if camV.X > maxX then maxX := camV.X;
        if camV.Y < minY then minY := camV.Y;
        if camV.Y > maxY then maxY := camV.Y;
        if camV.Z > maxZ then maxZ := camV.Z;
      end;
      CacheProjOk[e] := False;
      if camV.Z > FP_ONE then
      begin
        projX := TFixed((Int64(camV.X) * Int64(fov)) div camV.Z);
        projY := TFixed((Int64(camV.Y) * Int64(fov)) div camV.Z);
        CacheProjX[e] := centerX + FixedToInt(projX);
        CacheProjY[e] := centerY - FixedToInt(projY);
        CacheProjOk[e] := True;
      end;
    end;
    if maxZ <= FP_ONE then
      Continue;
    halfW := FixedFromInt(Cam.Viewport.W div 2);
    halfH := FixedFromInt(Cam.Viewport.H div 2);
    boundX := (Int64(maxZ) * Int64(halfW)) div fov;
    boundY := (Int64(maxZ) * Int64(halfH)) div fov;
    if (Int64(maxX) < -boundX) or (Int64(minX) > boundX) or
       (Int64(maxY) < -boundY) or (Int64(minY) > boundY) then
      Continue;

    for e := 0 to Length(mesh^.Faces) - 1 do
    begin
      Inc(Stats.FaceCount);
      v0 := CacheCamVerts[mesh^.Faces[e].V0];
      p0 := CacheCamVerts[mesh^.Faces[e].V1];
      p1 := CacheCamVerts[mesh^.Faces[e].V2];
      nCam := Mat3MulVec3(rotY, mesh^.FaceNormals[e]);
      nCam := RotateToCameraVec(Cam, nCam);
      nX64 := nCam.X;
      nY64 := nCam.Y;
      nZ64 := nCam.Z;
      cX64 := Int64(v0.X) + Int64(p0.X) + Int64(p1.X);
      cY64 := Int64(v0.Y) + Int64(p0.Y) + Int64(p1.Y);
      cZ64 := Int64(v0.Z) + Int64(p0.Z) + Int64(p1.Z);
      dot64 := (nX64 * cX64) + (nY64 * cY64) + (nZ64 * cZ64);
      CacheFaceFront[e] := dot64 < 0;
      if CacheFaceFront[e] then
        Inc(Stats.FaceFrontCount);
    end;

    hasAdj := Length(mesh^.EdgeFaces) = Length(mesh^.Edges);

    for e := 0 to Length(mesh^.Edges) - 1 do
    begin
      Inc(Stats.EdgeCount);
      drawEdge := True;
      if hasAdj and (Length(CacheFaceFront) > 0) then
      begin
        ef := mesh^.EdgeFaces[e];
        if (ef.Count = 2) and ef.Coplanar then
        begin
          drawEdge := False;
          Inc(Stats.EdgeCoplanarCount);
        end
        else
        begin
          drawEdge := False;
          if (ef.Count >= 1) and (ef.Face0 >= 0) and CacheFaceFront[ef.Face0] then
            drawEdge := True;
          if (not drawEdge) and (ef.Count >= 2) and (ef.Face1 >= 0) and CacheFaceFront[ef.Face1] then
            drawEdge := True;
        end;
      end;
      
      if not drawEdge then
      begin
        Inc(Stats.EdgeSkippedAdj);
        Continue;
      end;

      p0 := CacheVerts[mesh^.Edges[e].A];
      p1 := CacheVerts[mesh^.Edges[e].B];
      z1 := CacheCamVerts[mesh^.Edges[e].A].Z;
      z2 := CacheCamVerts[mesh^.Edges[e].B].Z;

      if CacheProjOk[mesh^.Edges[e].A] and CacheProjOk[mesh^.Edges[e].B] then
      begin
        sx1 := CacheProjX[mesh^.Edges[e].A];
        sy1 := CacheProjY[mesh^.Edges[e].A];
        sx2 := CacheProjX[mesh^.Edges[e].B];
        sy2 := CacheProjY[mesh^.Edges[e].B];
        S3DLineZBatchAddLine(Batch, sx1, sy1, sx2, sy2, z1, z2, mesh^.Color);
        Inc(Stats.EdgeProjected);
      end
      else
        Inc(Stats.EdgeSkippedProj);
    end;

    if Batch.Count > 1 then
      S3DLineZBatchSortByOctant(Batch);
  end;
end;

procedure BuildWireDepth(const Cam: TCamera3D; const World: TS3DWorld; var ZB: TS3DZBuffer);
var
  i, f: Integer;
  obj: TS3DObject;
  mesh: PS3DMesh;
  rotY: TMat3;
  v0: TVec3;
  sx1, sy1, sx2, sy2, sx3, sy3: Integer;
  z1, z2, z3: TFixed;

  function ProjectCam(const Cam: TCamera3D; const V: TVec3; out SX, SY: Integer): Boolean;
  var
    projX  : TFixed;
    projY  : TFixed;
    fov    : TFixed;
    centerX: Integer;
    centerY: Integer;
  begin
    Result := False;
    if V.Z <= FP_ONE then
      Exit;
    fov := Cam.Fov;
    if fov = 0 then
      fov := FixedFromInt(Cam.Viewport.W div 2);
    centerX := Cam.Viewport.X + (Cam.Viewport.W div 2);
    centerY := Cam.Viewport.Y + (Cam.Viewport.H div 2);
    projX := TFixed((Int64(V.X) * Int64(fov)) div V.Z);
    projY := TFixed((Int64(V.Y) * Int64(fov)) div V.Z);
    SX := centerX + FixedToInt(projX);
    SY := centerY - FixedToInt(projY);
    Result := True;
  end;
begin
  if (Cam = nil) then
    Exit;
  if (ZB.Width <= 0) or (ZB.Height <= 0) then
    Exit;
  if (Cam.Viewport.W <= 0) or (Cam.Viewport.H <= 0) then
    Exit;

  for i := 0 to World.Count - 1 do
  begin
    obj := World.GetObject(i);
    mesh := obj.Mesh;
    if mesh = nil then
      Continue;
    if Length(mesh^.Faces) = 0 then
      Continue;

    rotY := Mat3RotateY(obj.Rot.Y);
    EnsureVec3Len(DepthVerts, Length(mesh^.Vertices));
    EnsureVec3Len(DepthCamVerts, Length(mesh^.Vertices));
    for f := 0 to Length(mesh^.Vertices) - 1 do
    begin
      v0 := Mat3MulVec3(rotY, mesh^.Vertices[f]);
      v0 := Vec3Add(v0, obj.Pos);
      DepthVerts[f] := v0;
      DepthCamVerts[f] := WorldToCamera(Cam, v0);
    end;

    for f := 0 to Length(mesh^.Faces) - 1 do
    begin
      z1 := DepthCamVerts[mesh^.Faces[f].V0].Z;
      z2 := DepthCamVerts[mesh^.Faces[f].V1].Z;
      z3 := DepthCamVerts[mesh^.Faces[f].V2].Z;
      if (z1 <= FP_ONE) or (z2 <= FP_ONE) or (z3 <= FP_ONE) then
        Continue;
      if ProjectCam(Cam, DepthCamVerts[mesh^.Faces[f].V0], sx1, sy1) and
         ProjectCam(Cam, DepthCamVerts[mesh^.Faces[f].V1], sx2, sy2) and
         ProjectCam(Cam, DepthCamVerts[mesh^.Faces[f].V2], sx3, sy3) then
        S3DZFillTri(ZB, sx1, sy1, z1, sx2, sy2, z2, sx3, sy3, z3);
    end;
  end;
end;

end.
