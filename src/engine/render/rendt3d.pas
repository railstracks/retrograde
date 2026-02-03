unit RendT3D;

{$MODE OBJFPC}

interface

uses
  SysUtils,
  Render,
  Palette,
  S3DCore,
  S3DWorld,
  S3DRas;

type
  TTex3DRenderer = class
  private
    FZB: TS3DZBuffer;
    FWorld: TS3DWorld;
    procedure EnsureZ(W, H: Integer);
    procedure ClearZ;
  public
    procedure SetLighting(const World: TS3DWorld);
    procedure Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
  end;

implementation

procedure TTex3DRenderer.EnsureZ(W, H: Integer);
begin
  if (FZB.Width <> W) or (FZB.Height <> H) then
    S3DZInit(FZB, W, H);
end;

procedure TTex3DRenderer.ClearZ;
begin
  S3DZClear(FZB, High(TFixed));
end;

procedure TTex3DRenderer.SetLighting(const World: TS3DWorld);
begin
  FWorld := World;
end;

procedure TTex3DRenderer.Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
var
  i: Integer;
  tri: TS3DTri;
  idxs: array of Integer;
  j: Integer;
  key: Integer;
  keyMinY, keyMaxY: Integer;
  cmpMinY, cmpMaxY: Integer;
  rawRender: IRaw2DRender;
  raw: TRawSurface;
  rawPixels: PByte;
  rawStride: Integer;

  function Edge(Ax, Ay, Bx, By, Px, Py: Integer): Int64;
  begin
    Result := Int64(Py - Ay) * Int64(Bx - Ax) - Int64(Px - Ax) * Int64(By - Ay);
  end;

  function ShadePixel(const T: TS3DTri; W0, W1, W2, Area: Int64; Base: Byte): Byte;
  var
    intensity: Int64;
    iFixed: TFixed;
    n: TVec3;
    pos: TVec3;
    light: TS3DLight;
    dot: TFixed;
    delta: TVec3;
    dist: TFixed;
    atten: TFixed;
    ldir: TVec3;
    lfrom: TVec3;
    spot: TFixed;
    spotAtten: TFixed;
    lsum: TFixed;
    k: Integer;
  begin
    if T.UsePhong then
    begin
      if FWorld = nil then
        Exit(Base);

      n.X := TFixed((W0 * Int64(T.NX1) + W1 * Int64(T.NX2) + W2 * Int64(T.NX3)) div Area);
      n.Y := TFixed((W0 * Int64(T.NY1) + W1 * Int64(T.NY2) + W2 * Int64(T.NY3)) div Area);
      n.Z := TFixed((W0 * Int64(T.NZ1) + W1 * Int64(T.NZ2) + W2 * Int64(T.NZ3)) div Area);
      n := Vec3Normalize(n);

      pos.X := TFixed((W0 * Int64(T.WX1) + W1 * Int64(T.WX2) + W2 * Int64(T.WX3)) div Area);
      pos.Y := TFixed((W0 * Int64(T.WY1) + W1 * Int64(T.WY2) + W2 * Int64(T.WY3)) div Area);
      pos.Z := TFixed((W0 * Int64(T.WZ1) + W1 * Int64(T.WZ2) + W2 * Int64(T.WZ3)) div Area);

      if FWorld.LightCount = 0 then
        lsum := FP_ONE
      else
        lsum := 0;

      for k := 0 to FWorld.LightCount - 1 do
      begin
        light := FWorld.GetLight(k);
        case light.Kind of
          ltAmbient:
            lsum := lsum + light.Intensity;
          ltDirectional:
          begin
            dot := Vec3Dot(n, light.Dir);
            if dot > 0 then
              lsum := lsum + FixedMul(light.Intensity, dot);
          end;
          ltPoint:
          begin
            delta := Vec3Sub(light.Pos, pos);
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
            dot := Vec3Dot(n, ldir);
            if dot > 0 then
              lsum := lsum + FixedMul(light.Intensity, FixedMul(dot, atten));
          end;
          ltSpot:
          begin
            delta := Vec3Sub(light.Pos, pos);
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
            dot := Vec3Dot(n, ldir);
            if dot > 0 then
              lsum := lsum + FixedMul(light.Intensity, FixedMul(FixedMul(dot, atten), spotAtten));
          end;
        end;
      end;

      if lsum < 0 then lsum := 0;
      if lsum > FP_ONE then lsum := FP_ONE;
      lsum := FixedMul(lsum, T.Radiance);
      if lsum < 0 then lsum := 0;
      if lsum > FP_ONE then lsum := FP_ONE;
      Result := Palette.ShadeColor(Base, lsum);
      Exit;
    end;

    if T.UseIntensity then
    begin
      intensity := (W0 * Int64(T.I0)) + (W1 * Int64(T.I1)) + (W2 * Int64(T.I2));
      iFixed := TFixed(intensity div Area);
      if iFixed < 0 then iFixed := 0;
      if iFixed > FP_ONE then iFixed := FP_ONE;
      Result := Palette.ShadeColor(Base, iFixed);
      Exit;
    end;

    Result := Base;
  end;

  function SampleTex(const T: TS3DTri; W0, W1, W2, Area: Int64): Byte;
  var
    u, v: TFixed;
    tx, ty: Integer;
  begin
    u := TFixed((W0 * Int64(T.U1) + W1 * Int64(T.U2) + W2 * Int64(T.U3)) div Area);
    v := TFixed((W0 * Int64(T.V1) + W1 * Int64(T.V2) + W2 * Int64(T.V3)) div Area);
    if u < 0 then u := 0;
    if v < 0 then v := 0;
    if u > FP_ONE then u := FP_ONE;
    if v > FP_ONE then v := FP_ONE;
    if T.TexW <= 1 then
      tx := 0
    else
      tx := Integer((Int64(u) * Int64(T.TexW - 1)) div FP_ONE);
    if T.TexH <= 1 then
      ty := 0
    else
      ty := Integer((Int64(v) * Int64(T.TexH - 1)) div FP_ONE);
    Result := T.TexPixels[ty * T.TexStride + tx];
  end;

  procedure FillTriRaw(const T: TS3DTri);
  var
    minX, maxX, minY, maxY: Integer;
    area, w0, w1, w2: Int64;
    x, y: Integer;
    z: TFixed;
    idx: Integer;
    znum: Int64;
    w0Start, w1Start, w2Start: Int64;
    w0StepX, w1StepX, w2StepX: Int64;
    w0StepY, w1StepY, w2StepY: Int64;
    base, cval: Byte;
  begin
    area := Edge(T.X1, T.Y1, T.X2, T.Y2, T.X3, T.Y3);
    if area = 0 then
      Exit;

    minX := T.X1;
    if T.X2 < minX then minX := T.X2;
    if T.X3 < minX then minX := T.X3;
    maxX := T.X1;
    if T.X2 > maxX then maxX := T.X2;
    if T.X3 > maxX then maxX := T.X3;
    minY := T.Y1;
    if T.Y2 < minY then minY := T.Y2;
    if T.Y3 < minY then minY := T.Y3;
    maxY := T.Y1;
    if T.Y2 > maxY then maxY := T.Y2;
    if T.Y3 > maxY then maxY := T.Y3;

    if minX < 0 then minX := 0;
    if minY < 0 then minY := 0;
    if maxX >= FZB.Width then maxX := FZB.Width - 1;
    if maxY >= FZB.Height then maxY := FZB.Height - 1;

    w0StepX := -(T.Y3 - T.Y2);
    w1StepX := -(T.Y1 - T.Y3);
    w2StepX := -(T.Y2 - T.Y1);
    w0StepY := (T.X3 - T.X2);
    w1StepY := (T.X1 - T.X3);
    w2StepY := (T.X2 - T.X1);
    w0Start := Edge(T.X2, T.Y2, T.X3, T.Y3, minX, minY);
    w1Start := Edge(T.X3, T.Y3, T.X1, T.Y1, minX, minY);
    w2Start := Edge(T.X1, T.Y1, T.X2, T.Y2, minX, minY);

    for y := minY to maxY do
    begin
      w0 := w0Start;
      w1 := w1Start;
      w2 := w2Start;
      for x := minX to maxX do
      begin
        if ((w0 >= 0) and (w1 >= 0) and (w2 >= 0)) or
           ((w0 <= 0) and (w1 <= 0) and (w2 <= 0)) then
        begin
          znum := (w0 * Int64(T.Z1)) + (w1 * Int64(T.Z2)) + (w2 * Int64(T.Z3));
          z := TFixed(znum div area);
          idx := y * FZB.Width + x;
          if z <= FZB.Z[idx] then
          begin
            FZB.Z[idx] := z;
            base := SampleTex(T, w0, w1, w2, area);
            cval := ShadePixel(T, w0, w1, w2, area, base);
            rawPixels[y * rawStride + x] := cval;
          end;
        end;
        w0 := w0 + w0StepX;
        w1 := w1 + w1StepX;
        w2 := w2 + w2StepX;
      end;
      w0Start := w0Start + w0StepY;
      w1Start := w1Start + w1StepY;
      w2Start := w2Start + w2StepY;
    end;
  end;

  procedure FillTriPixel(const T: TS3DTri);
  var
    minX, maxX, minY, maxY: Integer;
    area, w0, w1, w2: Int64;
    x, y: Integer;
    z: TFixed;
    idx: Integer;
    znum: Int64;
    w0Start, w1Start, w2Start: Int64;
    w0StepX, w1StepX, w2StepX: Int64;
    w0StepY, w1StepY, w2StepY: Int64;
    base, cval: Byte;
  begin
    area := Edge(T.X1, T.Y1, T.X2, T.Y2, T.X3, T.Y3);
    if area = 0 then
      Exit;

    minX := T.X1;
    if T.X2 < minX then minX := T.X2;
    if T.X3 < minX then minX := T.X3;
    maxX := T.X1;
    if T.X2 > maxX then maxX := T.X2;
    if T.X3 > maxX then maxX := T.X3;
    minY := T.Y1;
    if T.Y2 < minY then minY := T.Y2;
    if T.Y3 < minY then minY := T.Y3;
    maxY := T.Y1;
    if T.Y2 > maxY then maxY := T.Y2;
    if T.Y3 > maxY then maxY := T.Y3;

    if minX < 0 then minX := 0;
    if minY < 0 then minY := 0;
    if maxX >= FZB.Width then maxX := FZB.Width - 1;
    if maxY >= FZB.Height then maxY := FZB.Height - 1;

    w0StepX := -(T.Y3 - T.Y2);
    w1StepX := -(T.Y1 - T.Y3);
    w2StepX := -(T.Y2 - T.Y1);
    w0StepY := (T.X3 - T.X2);
    w1StepY := (T.X1 - T.X3);
    w2StepY := (T.X2 - T.X1);
    w0Start := Edge(T.X2, T.Y2, T.X3, T.Y3, minX, minY);
    w1Start := Edge(T.X3, T.Y3, T.X1, T.Y1, minX, minY);
    w2Start := Edge(T.X1, T.Y1, T.X2, T.Y2, minX, minY);

    for y := minY to maxY do
    begin
      w0 := w0Start;
      w1 := w1Start;
      w2 := w2Start;
      for x := minX to maxX do
      begin
        if ((w0 >= 0) and (w1 >= 0) and (w2 >= 0)) or
           ((w0 <= 0) and (w1 <= 0) and (w2 <= 0)) then
        begin
          znum := (w0 * Int64(T.Z1)) + (w1 * Int64(T.Z2)) + (w2 * Int64(T.Z3));
          z := TFixed(znum div area);
          idx := y * FZB.Width + x;
          if z <= FZB.Z[idx] then
          begin
            FZB.Z[idx] := z;
            base := SampleTex(T, w0, w1, w2, area);
            cval := ShadePixel(T, w0, w1, w2, area, base);
            R.Pixel(x, y, cval);
          end;
        end;
        w0 := w0 + w0StepX;
        w1 := w1 + w1StepX;
        w2 := w2 + w2StepX;
      end;
      w0Start := w0Start + w0StepY;
      w1Start := w1Start + w1StepY;
      w2Start := w2Start + w2StepY;
    end;
  end;
begin
  if R = nil then
    Exit;
  if Batch.Count <= 0 then
    Exit;

  if Batch.Count > 1 then
  begin
    SetLength(idxs, Batch.Count);
    for i := 0 to Batch.Count - 1 do
      idxs[i] := i;
    for i := 1 to Batch.Count - 1 do
    begin
      key := idxs[i];
      keyMinY := Batch.Tris[key].Y1;
      keyMaxY := Batch.Tris[key].Y1;
      if Batch.Tris[key].Y2 < keyMinY then keyMinY := Batch.Tris[key].Y2;
      if Batch.Tris[key].Y3 < keyMinY then keyMinY := Batch.Tris[key].Y3;
      if Batch.Tris[key].Y2 > keyMaxY then keyMaxY := Batch.Tris[key].Y2;
      if Batch.Tris[key].Y3 > keyMaxY then keyMaxY := Batch.Tris[key].Y3;
      j := i - 1;
      while j >= 0 do
      begin
        cmpMinY := Batch.Tris[idxs[j]].Y1;
        cmpMaxY := Batch.Tris[idxs[j]].Y1;
        if Batch.Tris[idxs[j]].Y2 < cmpMinY then cmpMinY := Batch.Tris[idxs[j]].Y2;
        if Batch.Tris[idxs[j]].Y3 < cmpMinY then cmpMinY := Batch.Tris[idxs[j]].Y3;
        if Batch.Tris[idxs[j]].Y2 > cmpMaxY then cmpMaxY := Batch.Tris[idxs[j]].Y2;
        if Batch.Tris[idxs[j]].Y3 > cmpMaxY then cmpMaxY := Batch.Tris[idxs[j]].Y3;
        if (cmpMinY < keyMinY) or ((cmpMinY = keyMinY) and (cmpMaxY <= keyMaxY)) then
          Break;
        idxs[j + 1] := idxs[j];
        Dec(j);
      end;
      idxs[j + 1] := key;
    end;
  end;

  if Supports(R, IRaw2DRender, rawRender) then
  begin
    raw := rawRender.RawSurface;
    if (raw.Pixels = nil) or (raw.Width <= 0) or (raw.Height <= 0) then
      Exit;
    rawPixels := raw.Pixels;
    rawStride := raw.Stride;
    EnsureZ(raw.Width, raw.Height);
    ClearZ;
    if Length(idxs) = Batch.Count then
    begin
      for i := 0 to Batch.Count - 1 do
      begin
        tri := Batch.Tris[idxs[i]];
        FillTriRaw(tri);
      end;
    end
    else
    begin
      for i := 0 to Batch.Count - 1 do
      begin
        tri := Batch.Tris[i];
        FillTriRaw(tri);
      end;
    end;
    Exit;
  end;

  EnsureZ(R.Surface.Width, R.Surface.Height);
  ClearZ;
  if Length(idxs) = Batch.Count then
  begin
    for i := 0 to Batch.Count - 1 do
    begin
      tri := Batch.Tris[idxs[i]];
      FillTriPixel(tri);
    end;
  end
  else
  begin
    for i := 0 to Batch.Count - 1 do
    begin
      tri := Batch.Tris[i];
      FillTriPixel(tri);
    end;
  end;
end;

end.
