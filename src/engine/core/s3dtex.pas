unit S3DTex;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DWorld,
  S3DMesh,
  S3DRas,
  S3S_Flat,
  Tex2D,
  Render,
  Math;

type
  TTexShadeMode = (tsUnlit, tsLambert, tsGouraud, tsPhong);

procedure BuildTexturedBatch(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  const TexList: array of TTexture2D;
  Mode: TTexShadeMode;
  var Batch: TS3DTriBatch
);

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

procedure BuildTexturedBatch(
  const Cam: TCamera3D;
  const World: TS3DWorld;
  const TexList: array of TTexture2D;
  Mode: TTexShadeMode;
  var Batch: TS3DTriBatch
);
var
  i, f: Integer;
  obj: TS3DObject;
  mesh: PS3DMesh;
  rotY: TMat3;
  v0, v1, v2: TVec3;
  camV: TVec3;
  nWorld: TVec3;
  faceCenter: TVec3;
  cx, cy, cz: Int64;
  nCam: TVec3;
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
  tri: TS3DTri;
  idx0, idx1, idx2: Integer;
  texRaw: TRawSurface;
  texOk: Boolean;
  texIndex: Integer;
  texPtr: TTexture2D;
  faceScale, faceOffset: TVec2;
  faceRot: TFixed;
  uv: TVec2;
  c, s: TFixed;
  a: Double;
  pivot: TFixed;
  intensity: TFixed;
  nWorld0, nWorld1, nWorld2: TVec3;
  useRot: Boolean;
  useScale: Boolean;

  function ApplyUV(const InUV: TVec2): TVec2;
  var
    uu, vv: TFixed;
  begin
    uu := InUV.U;
    vv := InUV.V;
    if useScale then
    begin
      uu := FixedMul(uu, faceScale.U);
      vv := FixedMul(vv, faceScale.V);
    end;
    uu := uu - pivot;
    vv := vv - pivot;
    if useRot then
    begin
      Result.U := FixedMul(uu, c) - FixedMul(vv, s);
      Result.V := FixedMul(uu, s) + FixedMul(vv, c);
      uu := Result.U;
      vv := Result.V;
    end;
    Result.U := uu + pivot + faceOffset.U;
    Result.V := vv + pivot + faceOffset.V;
  end;
begin
  S3DTriBatchClear(Batch);
  if (Cam = nil) or (Length(TexList) = 0) then
    Exit;
  if (Cam.Viewport.W <= 0) or (Cam.Viewport.H <= 0) then
    Exit;

  if TexList[0] = nil then
    Exit;

  for i := 0 to World.Count - 1 do
  begin
    obj := World.GetObject(i);
    mesh := obj.Mesh;
    if mesh = nil then
      Continue;
    if Length(mesh^.Faces) = 0 then
      Continue;
    if Length(mesh^.FaceNormals) <> Length(mesh^.Faces) then
      S3DMeshBuildFaceNormals(mesh^);
    if Length(mesh^.VertexNormals) <> Length(mesh^.Vertices) then
      S3DMeshBuildVertexNormals(mesh^);
    if Length(mesh^.TexCoords) <> Length(mesh^.Vertices) then
      Continue;

    rotY := Mat3RotateY(obj.Rot.Y);
    fov := Cam.Fov;
    if fov = 0 then
      fov := FixedFromInt(Cam.Viewport.W div 2);
    centerX := Cam.Viewport.X + (Cam.Viewport.W div 2);
    centerY := Cam.Viewport.Y + (Cam.Viewport.H div 2);
    pivot := FP_ONE div 2;

    EnsureVec3Len(CacheVerts, Length(mesh^.Vertices));
    EnsureVec3Len(CacheCamVerts, Length(mesh^.Vertices));
    EnsureBoolLen(CacheFaceFront, Length(mesh^.Faces));
    EnsureIntLen(CacheProjX, Length(mesh^.Vertices));
    EnsureIntLen(CacheProjY, Length(mesh^.Vertices));
    EnsureBoolLen(CacheProjOk, Length(mesh^.Vertices));

    for f := 0 to Length(mesh^.Vertices) - 1 do
    begin
      v0 := Mat3MulVec3(rotY, mesh^.Vertices[f]);
      v0 := Vec3Add(v0, obj.Pos);
      CacheVerts[f] := v0;
      camV := WorldToCamera(Cam, v0);
      CacheCamVerts[f] := camV;
      if f = 0 then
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
      CacheProjOk[f] := False;
      if camV.Z > FP_ONE then
      begin
        CacheProjX[f] := centerX + FixedToInt(TFixed((Int64(camV.X) * Int64(fov)) div camV.Z));
        CacheProjY[f] := centerY - FixedToInt(TFixed((Int64(camV.Y) * Int64(fov)) div camV.Z));
        CacheProjOk[f] := True;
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

    for f := 0 to Length(mesh^.Faces) - 1 do
    begin
      v0 := CacheCamVerts[mesh^.Faces[f].V0];
      v1 := CacheCamVerts[mesh^.Faces[f].V1];
      v2 := CacheCamVerts[mesh^.Faces[f].V2];
      if (v0.Z <= FP_ONE) or (v1.Z <= FP_ONE) or (v2.Z <= FP_ONE) then
        Continue;

      nWorld := Mat3MulVec3(rotY, mesh^.FaceNormals[f]);
      nCam := RotateToCameraVec(Cam, nWorld);
      nX64 := nCam.X;
      nY64 := nCam.Y;
      nZ64 := nCam.Z;
      cX64 := Int64(v0.X) + Int64(v1.X) + Int64(v2.X);
      cY64 := Int64(v0.Y) + Int64(v1.Y) + Int64(v2.Y);
      cZ64 := Int64(v0.Z) + Int64(v1.Z) + Int64(v2.Z);
      dot64 := (nX64 * cX64) + (nY64 * cY64) + (nZ64 * cZ64);
      CacheFaceFront[f] := dot64 < 0;
      if not CacheFaceFront[f] then
        Continue;

      idx0 := mesh^.Faces[f].V0;
      idx1 := mesh^.Faces[f].V1;
      idx2 := mesh^.Faces[f].V2;

      if not (CacheProjOk[idx0] and CacheProjOk[idx1] and CacheProjOk[idx2]) then
        Continue;

      tri.X1 := CacheProjX[idx0];
      tri.Y1 := CacheProjY[idx0];
      tri.Z1 := v0.Z;
      tri.X2 := CacheProjX[idx1];
      tri.Y2 := CacheProjY[idx1];
      tri.Z2 := v1.Z;
      tri.X3 := CacheProjX[idx2];
      tri.Y3 := CacheProjY[idx2];
      tri.Z3 := v2.Z;

      texIndex := 0;
      if Length(mesh^.FaceTex) = Length(mesh^.Faces) then
        texIndex := mesh^.FaceTex[f];
      if (texIndex < 0) or (texIndex >= Length(TexList)) or (TexList[texIndex] = nil) then
        texIndex := 0;
      texPtr := TexList[texIndex];
      texRaw := texPtr.Raw;
      texOk := (texRaw.Pixels <> nil) and (texRaw.Width > 0) and (texRaw.Height > 0);
      if not texOk then
        Continue;

      faceScale := Vec2(FP_ONE, FP_ONE);
      faceOffset := Vec2(0, 0);
      faceRot := 0;
      if Length(mesh^.FaceUVScale) = Length(mesh^.Faces) then
        faceScale := mesh^.FaceUVScale[f];
      if Length(mesh^.FaceUVOffset) = Length(mesh^.Faces) then
        faceOffset := mesh^.FaceUVOffset[f];
      if Length(mesh^.FaceUVRot) = Length(mesh^.Faces) then
        faceRot := mesh^.FaceUVRot[f];

      useScale := (faceScale.U <> FP_ONE) or (faceScale.V <> FP_ONE);
      useRot := faceRot <> 0;
      if useRot then
      begin
        a := faceRot / FP_ONE;
        c := FixedFromFloat(Cos(a));
        s := FixedFromFloat(Sin(a));
      end;

      uv := ApplyUV(mesh^.TexCoords[idx0]);
      tri.U1 := uv.U;
      tri.V1 := uv.V;
      uv := ApplyUV(mesh^.TexCoords[idx1]);
      tri.U2 := uv.U;
      tri.V2 := uv.V;
      uv := ApplyUV(mesh^.TexCoords[idx2]);
      tri.U3 := uv.U;
      tri.V3 := uv.V;

      tri.TexPixels := texRaw.Pixels;
      tri.TexW := texRaw.Width;
      tri.TexH := texRaw.Height;
      tri.TexStride := texRaw.Stride;
      tri.HasTexture := True;

      tri.BaseColor := mesh^.Color;
      tri.UseIntensity := False;
      tri.UsePhong := False;
      tri.Radiance := mesh^.Radiance;

      case Mode of
        tsUnlit:
          tri.UseIntensity := False;
        tsLambert:
        begin
          cx := Int64(CacheVerts[idx0].X) + Int64(CacheVerts[idx1].X) + Int64(CacheVerts[idx2].X);
          cy := Int64(CacheVerts[idx0].Y) + Int64(CacheVerts[idx1].Y) + Int64(CacheVerts[idx2].Y);
          cz := Int64(CacheVerts[idx0].Z) + Int64(CacheVerts[idx1].Z) + Int64(CacheVerts[idx2].Z);
          faceCenter := Vec3(TFixed(cx div 3), TFixed(cy div 3), TFixed(cz div 3));
          intensity := S3DShadeFaceIntensity(World, obj, f, nWorld, faceCenter);
          tri.I0 := intensity;
          tri.I1 := intensity;
          tri.I2 := intensity;
          tri.UseIntensity := True;
        end;
        tsGouraud:
        begin
          nWorld0 := Mat3MulVec3(rotY, mesh^.VertexNormals[idx0]);
          tri.I0 := S3DShadeVertexIntensity(World, obj, f, CacheVerts[idx0], nWorld0);
          nWorld1 := Mat3MulVec3(rotY, mesh^.VertexNormals[idx1]);
          tri.I1 := S3DShadeVertexIntensity(World, obj, f, CacheVerts[idx1], nWorld1);
          nWorld2 := Mat3MulVec3(rotY, mesh^.VertexNormals[idx2]);
          tri.I2 := S3DShadeVertexIntensity(World, obj, f, CacheVerts[idx2], nWorld2);
          tri.UseIntensity := True;
        end;
        tsPhong:
        begin
          tri.UsePhong := True;
          tri.WX1 := CacheVerts[idx0].X;
          tri.WY1 := CacheVerts[idx0].Y;
          tri.WZ1 := CacheVerts[idx0].Z;
          tri.WX2 := CacheVerts[idx1].X;
          tri.WY2 := CacheVerts[idx1].Y;
          tri.WZ2 := CacheVerts[idx1].Z;
          tri.WX3 := CacheVerts[idx2].X;
          tri.WY3 := CacheVerts[idx2].Y;
          tri.WZ3 := CacheVerts[idx2].Z;
          nWorld0 := Mat3MulVec3(rotY, mesh^.VertexNormals[idx0]);
          nWorld1 := Mat3MulVec3(rotY, mesh^.VertexNormals[idx1]);
          nWorld2 := Mat3MulVec3(rotY, mesh^.VertexNormals[idx2]);
          tri.NX1 := nWorld0.X;
          tri.NY1 := nWorld0.Y;
          tri.NZ1 := nWorld0.Z;
          tri.NX2 := nWorld1.X;
          tri.NY2 := nWorld1.Y;
          tri.NZ2 := nWorld1.Z;
          tri.NX3 := nWorld2.X;
          tri.NY3 := nWorld2.Y;
          tri.NZ3 := nWorld2.Z;
        end;
      end;

      S3DTriBatchAdd(Batch, tri);
    end;
  end;
end;

end.
