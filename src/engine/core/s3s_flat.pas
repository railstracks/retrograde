unit S3S_Flat;

{$MODE OBJFPC}

interface

uses
  S3DCore,
  S3DWorld,
  S3DMesh,
  S3Shade,
  Palette;

function S3DShadeFlat(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): Byte;

function S3DShadeVertexFlat(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const VertPosWorld: TVec3;
  const VertNormalWorld: TVec3
): Byte;

function S3DShadeVertexIntensity(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const VertPosWorld: TVec3;
  const VertNormalWorld: TVec3
): TFixed;

function S3DShadeFaceIntensity(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): TFixed;

implementation

function ClampFixed(Value: TFixed): TFixed;
begin
  if Value < 0 then
    Exit(0);
  if Value > FP_ONE then
    Exit(FP_ONE);
  Result := Value;
end;

function S3DShadeFlat(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): Byte;
var
  mesh: PS3DMesh;
  faceRad: TFixed;
  intensity: TFixed;
  light: TS3DLight;
  dot: TFixed;
  delta: TVec3;
  dist: TFixed;
  atten: TFixed;
  ldir: TVec3;
  lfrom: TVec3;
  spot: TFixed;
  spotAtten: TFixed;
  i: Integer;
begin
  mesh := Obj.Mesh;
  if mesh = nil then
    Exit(0);

  faceRad := mesh^.Radiance;
  if Length(mesh^.FaceRadiance) = Length(mesh^.Faces) then
    faceRad := mesh^.FaceRadiance[FaceIndex];

  if World.LightCount = 0 then
    intensity := FP_ONE
  else
    intensity := 0;

  for i := 0 to World.LightCount - 1 do
  begin
    light := World.GetLight(i);
    case light.Kind of
      ltAmbient:
        intensity := intensity + light.Intensity;
      ltDirectional:
      begin
        dot := Vec3Dot(FaceNormalWorld, light.Dir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, dot);
      end;
      ltPoint:
      begin
        delta := Vec3Sub(light.Pos, FaceCenterWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;
        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        dot := Vec3Dot(FaceNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(dot, atten));
      end;
      ltSpot:
      begin
        delta := Vec3Sub(light.Pos, FaceCenterWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;

        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        lfrom := Vec3Scale(ldir, -FP_ONE);
        spot := Vec3Dot(lfrom, light.Dir);
        if spot >= light.InnerCos then
          spotAtten := FP_ONE
        else if spot <= light.OuterCos then
          spotAtten := 0
        else
        begin
          if light.InnerCos = light.OuterCos then
            spotAtten := 0
          else
            spotAtten := FixedDiv(spot - light.OuterCos, light.InnerCos - light.OuterCos);
        end;

        dot := Vec3Dot(FaceNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(FixedMul(dot, atten), spotAtten));
      end;
    end;
  end;

  intensity := ClampFixed(intensity);
  intensity := ClampFixed(FixedMul(intensity, faceRad));
  Result := Palette.ShadeColor(mesh^.Color, intensity);
end;

function S3DShadeVertexFlat(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const VertPosWorld: TVec3;
  const VertNormalWorld: TVec3
): Byte;
var
  mesh: PS3DMesh;
  faceRad: TFixed;
  intensity: TFixed;
  light: TS3DLight;
  dot: TFixed;
  delta: TVec3;
  dist: TFixed;
  atten: TFixed;
  ldir: TVec3;
  lfrom: TVec3;
  spot: TFixed;
  spotAtten: TFixed;
  i: Integer;
begin
  mesh := Obj.Mesh;
  if mesh = nil then
    Exit(0);

  faceRad := mesh^.Radiance;
  if Length(mesh^.FaceRadiance) = Length(mesh^.Faces) then
    faceRad := mesh^.FaceRadiance[FaceIndex];

  if World.LightCount = 0 then
    intensity := FP_ONE
  else
    intensity := 0;

  for i := 0 to World.LightCount - 1 do
  begin
    light := World.GetLight(i);
    case light.Kind of
      ltAmbient:
        intensity := intensity + light.Intensity;
      ltDirectional:
      begin
        dot := Vec3Dot(VertNormalWorld, light.Dir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, dot);
      end;
      ltPoint:
      begin
        delta := Vec3Sub(light.Pos, VertPosWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;
        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        dot := Vec3Dot(VertNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(dot, atten));
      end;
      ltSpot:
      begin
        delta := Vec3Sub(light.Pos, VertPosWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;

        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        lfrom := Vec3Scale(ldir, -FP_ONE);
        spot := Vec3Dot(lfrom, light.Dir);
        if spot >= light.InnerCos then
          spotAtten := FP_ONE
        else if spot <= light.OuterCos then
          spotAtten := 0
        else
        begin
          if light.InnerCos = light.OuterCos then
            spotAtten := 0
          else
            spotAtten := FixedDiv(spot - light.OuterCos, light.InnerCos - light.OuterCos);
        end;

        dot := Vec3Dot(VertNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(FixedMul(dot, atten), spotAtten));
      end;
    end;
  end;

  intensity := ClampFixed(intensity);
  intensity := ClampFixed(FixedMul(intensity, faceRad));
  Result := Palette.ShadeColor(mesh^.Color, intensity);
end;

function S3DShadeVertexIntensity(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const VertPosWorld: TVec3;
  const VertNormalWorld: TVec3
): TFixed;
var
  mesh: PS3DMesh;
  faceRad: TFixed;
  intensity: TFixed;
  light: TS3DLight;
  dot: TFixed;
  delta: TVec3;
  dist: TFixed;
  atten: TFixed;
  ldir: TVec3;
  lfrom: TVec3;
  spot: TFixed;
  spotAtten: TFixed;
  i: Integer;
begin
  mesh := Obj.Mesh;
  if mesh = nil then
    Exit(0);

  faceRad := mesh^.Radiance;
  if Length(mesh^.FaceRadiance) = Length(mesh^.Faces) then
    faceRad := mesh^.FaceRadiance[FaceIndex];

  if World.LightCount = 0 then
    intensity := FP_ONE
  else
    intensity := 0;

  for i := 0 to World.LightCount - 1 do
  begin
    light := World.GetLight(i);
    case light.Kind of
      ltAmbient:
        intensity := intensity + light.Intensity;
      ltDirectional:
      begin
        dot := Vec3Dot(VertNormalWorld, light.Dir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, dot);
      end;
      ltPoint:
      begin
        delta := Vec3Sub(light.Pos, VertPosWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;
        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        dot := Vec3Dot(VertNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(dot, atten));
      end;
      ltSpot:
      begin
        delta := Vec3Sub(light.Pos, VertPosWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;

        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        lfrom := Vec3Scale(ldir, -FP_ONE);
        spot := Vec3Dot(lfrom, light.Dir);
        if spot >= light.InnerCos then
          spotAtten := FP_ONE
        else if spot <= light.OuterCos then
          spotAtten := 0
        else
        begin
          if light.InnerCos = light.OuterCos then
            spotAtten := 0
          else
            spotAtten := FixedDiv(spot - light.OuterCos, light.InnerCos - light.OuterCos);
        end;

        dot := Vec3Dot(VertNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(FixedMul(dot, atten), spotAtten));
      end;
    end;
  end;

  intensity := ClampFixed(intensity);
  Result := ClampFixed(FixedMul(intensity, faceRad));
end;

function S3DShadeFaceIntensity(
  const World: TS3DWorld;
  const Obj: TS3DObject;
  FaceIndex: Integer;
  const FaceNormalWorld: TVec3;
  const FaceCenterWorld: TVec3
): TFixed;
var
  mesh: PS3DMesh;
  faceRad: TFixed;
  intensity: TFixed;
  light: TS3DLight;
  dot: TFixed;
  delta: TVec3;
  dist: TFixed;
  atten: TFixed;
  ldir: TVec3;
  lfrom: TVec3;
  spot: TFixed;
  spotAtten: TFixed;
  i: Integer;
begin
  mesh := Obj.Mesh;
  if mesh = nil then
    Exit(0);

  faceRad := mesh^.Radiance;
  if Length(mesh^.FaceRadiance) = Length(mesh^.Faces) then
    faceRad := mesh^.FaceRadiance[FaceIndex];

  if World.LightCount = 0 then
    intensity := FP_ONE
  else
    intensity := 0;

  for i := 0 to World.LightCount - 1 do
  begin
    light := World.GetLight(i);
    case light.Kind of
      ltAmbient:
        intensity := intensity + light.Intensity;
      ltDirectional:
      begin
        dot := Vec3Dot(FaceNormalWorld, light.Dir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, dot);
      end;
      ltPoint:
      begin
        delta := Vec3Sub(light.Pos, FaceCenterWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;
        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        dot := Vec3Dot(FaceNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(dot, atten));
      end;
      ltSpot:
      begin
        delta := Vec3Sub(light.Pos, FaceCenterWorld);
        dist := Vec3Length(delta);
        if dist <= 0 then
          Continue;
        if light.Range > 0 then
        begin
          if dist >= light.Range then
            Continue;
          atten := FixedDiv(light.Range - dist, light.Range);
        end
        else
          atten := FP_ONE;

        ldir := Vec3Scale(delta, FixedDiv(FP_ONE, dist));
        lfrom := Vec3Scale(ldir, -FP_ONE);
        spot := Vec3Dot(lfrom, light.Dir);
        if spot >= light.InnerCos then
          spotAtten := FP_ONE
        else if spot <= light.OuterCos then
          spotAtten := 0
        else
        begin
          if light.InnerCos = light.OuterCos then
            spotAtten := 0
          else
            spotAtten := FixedDiv(spot - light.OuterCos, light.InnerCos - light.OuterCos);
        end;

        dot := Vec3Dot(FaceNormalWorld, ldir);
        if dot > 0 then
          intensity := intensity + FixedMul(light.Intensity, FixedMul(FixedMul(dot, atten), spotAtten));
      end;
    end;
  end;

  intensity := ClampFixed(intensity);
  Result := ClampFixed(FixedMul(intensity, faceRad));
end;

end.
