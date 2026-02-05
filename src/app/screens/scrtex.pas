unit ScrTex;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState,
  Render,
  AppPerf,
  S3DCore,
  S3DWorld,
  S3DAct,
  S3DMesh,
  S3DRas,
  S3DTex,
  S3S_Flat,
  RendT3D,
  Tex2D,
  PCX,
  SysUtils,
  Math;

type
  TTexShaderMode = (tmUnlit, tmLambert, tmGouraud, tmPhong);

  TTexScreen = class(TScreen)
  private
    FWorld    : TS3DWorld;
    FCam      : TCamera3D;
    FRenderer : TTex3DRenderer;
    FBatch    : TS3DTriBatch;
    FMesh     : TS3DMesh;
    FShaderMode  : TTexShaderMode;
    FShaderHeld  : Boolean;
    FTexList  : array of TTexture2D;
    FTexOk    : Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Enter; override;
    procedure Leave; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

implementation

function AssetPath(const Rel: String): String;
var
  base : String;
  candidate : String;
begin
  base := ExtractFilePath(ParamStr(0));
  if base = '' then
    base := '.' + PathDelim;
  candidate := IncludeTrailingPathDelimiter(base) + Rel;
  if FileExists(candidate) then
    Result := candidate
  else
    Result := Rel;
end;

constructor TTexScreen.Create;
begin
  inherited Create;
  FWorld := TS3DWorld.Create;
  FCam := TCamera3D.Create;
  FRenderer := TTex3DRenderer.Create;
  S3DTriBatchInit(FBatch, 64);
  FShaderMode := tmLambert;
  FShaderHeld := False;
  SetLength(FTexList, 0);
  FTexOk := False;
end;

destructor TTexScreen.Destroy;
begin
  if Length(FTexList) > 0 then
  begin
    if Assigned(FTexList[0]) then
      FTexList[0].Free;
    if (Length(FTexList) > 1) and Assigned(FTexList[1]) then
      FTexList[1].Free;
  end;
  FRenderer.Free;
  FCam.Free;
  FWorld.Free;
  inherited Destroy;
end;

procedure TTexScreen.Enter;
var
  obj: TS3DObject;
  texPath: String;
  texPath2: String;
  transparent: Integer;
  i: Integer;
begin
  S3DMeshInitCubeUV(FMesh, FixedFromInt(200), 14);
  FWorld.Clear;
  FWorld.InitObject(obj, @FMesh);
  obj.Pos := Vec3(0, 0, 0);
  obj.Rot := Vec3(0, 0, 0);
  obj.Collidable := False;
  FWorld.AddObject(obj);

  FWorld.ClearLights;
  FWorld.AddAmbientLight(FixedFromFloat(0.25));
  FWorld.AddSpotLight(
    FixedFromFloat(0.85),
    Vec3(FixedFromInt(0), FixedFromInt(250), FixedFromInt(-200)),
    Vec3Normalize(Vec3(FixedFromInt(0), FixedFromInt(-250), FixedFromInt(200))),
    FixedFromInt(1200),
    FixedFromFloat(Cos(DegToRad(45))),
    FixedFromFloat(Cos(DegToRad(70)))
  );

  FShaderMode := tmLambert;
  FShaderHeld := False;

  SetLength(FTexList, 2);
  texPath := AssetPath('assets' + PathDelim + 'pcx' + PathDelim + 'grass.pcx');
  texPath2 := AssetPath('assets' + PathDelim + 'pcx' + PathDelim + 'mcrate.pcx');
  if Assigned(FTexList[0]) then
    FreeAndNil(FTexList[0]);
  if Assigned(FTexList[1]) then
    FreeAndNil(FTexList[1]);
  FTexOk := LoadPCXTexture(texPath, $FFFFFFFF, FTexList[0], transparent);
  FTexOk := FTexOk and LoadPCXTexture(texPath2, $FFFFFFFF, FTexList[1], transparent);

  if Length(FMesh.FaceTex) = Length(FMesh.Faces) then
  begin
    for i := 0 to Length(FMesh.Faces) - 1 do
      FMesh.FaceTex[i] := 0;
    if Length(FMesh.FaceTex) >= 12 then
    begin
      FMesh.FaceTex[4] := 1;
      FMesh.FaceTex[5] := 1;
      FMesh.FaceTex[6] := 1;
      FMesh.FaceTex[7] := 1;
    end;
  end;
  if Length(FMesh.FaceUVScale) = Length(FMesh.Faces) then
  begin
    for i := 0 to Length(FMesh.FaceUVScale) - 1 do
    begin
      FMesh.FaceUVScale[i] := Vec2(FP_ONE, FP_ONE);
      FMesh.FaceUVOffset[i] := Vec2(0, 0);
      FMesh.FaceUVRot[i] := 0;
    end;
    if Length(FMesh.FaceUVScale) >= 12 then
    begin
      FMesh.FaceUVScale[8] := Vec2(FixedFromInt(2), FixedFromInt(2));
      FMesh.FaceUVScale[9] := Vec2(FixedFromInt(2), FixedFromInt(2));
      FMesh.FaceUVScale[10] := Vec2(FixedFromInt(2), FixedFromInt(2));
      FMesh.FaceUVScale[11] := Vec2(FixedFromInt(2), FixedFromInt(2));
      FMesh.FaceUVRot[8] := FixedFromFloat(DegToRad(20));
      FMesh.FaceUVOffset[9] := Vec2(FixedFromFloat(0.1), FixedFromFloat(0.05));
    end;
  end;

  FCam.Pos := Vec3(FixedFromInt(0), FixedFromInt(200), FixedFromInt(-600));
  FCam.Rot := Vec3(0, 0, 0);
  CameraLookAt(FCam, Vec3(0, 0, 0));
end;

procedure TTexScreen.Leave;
begin
  FWorld.Clear;
end;

procedure TTexScreen.Update(const Input: TInpState);
var
  obj: TS3DObject;
  moveStep: TFixed;
  rotStep: TFixed;
  zoomStep: TFixed;
begin
  rotStep := FixedFromFloat(0.05);
  if Input.Buttons[BTN_Q].Pressed then
  begin
    obj := FWorld.GetObject(0);
    obj.Rot.Y := obj.Rot.Y - rotStep;
    FWorld.SetObject(0, obj);
  end;
  if Input.Buttons[BTN_E].Pressed then
  begin
    obj := FWorld.GetObject(0);
    obj.Rot.Y := obj.Rot.Y + rotStep;
    FWorld.SetObject(0, obj);
  end;

  moveStep := FixedFromInt(12);
  if Input.Buttons[BTN_LEFT].Pressed then
    S3DMoveLeft(FWorld, 0, moveStep);
  if Input.Buttons[BTN_RIGHT].Pressed then
    S3DMoveRight(FWorld, 0, moveStep);

  zoomStep := FixedFromInt(16);
  if Input.Buttons[BTN_UP].Pressed then
    FCam.Pos.Z := FCam.Pos.Z + zoomStep;
  if Input.Buttons[BTN_DOWN].Pressed then
    FCam.Pos.Z := FCam.Pos.Z - zoomStep;

  if Input.Buttons[BTN_S].Pressed then
  begin
    if not FShaderHeld then
    begin
      case FShaderMode of
        tmUnlit: FShaderMode := tmLambert;
        tmLambert: FShaderMode := tmGouraud;
        tmGouraud: FShaderMode := tmPhong;
        tmPhong: FShaderMode := tmUnlit;
      end;
      FShaderHeld := True;
    end;
  end
  else
    FShaderHeld := False;

  CameraLookAt(FCam, Vec3(0, 0, 0));
end;

procedure TTexScreen.RenderBasic2D(const R: IBasic2DRender);
var
  w, h: Integer;
  x, y: Integer;
  ch: Char;
  glyph: array[0..4] of Byte;
  row, col: Integer;
  mask: Byte;
  s: String;
const
  GLYPH_S: array[0..4] of Byte = (7, 4, 7, 1, 7);
  GLYPH_H: array[0..4] of Byte = (5, 5, 7, 5, 5);
  GLYPH_D: array[0..4] of Byte = (6, 5, 5, 5, 6);
  GLYPH_COLON: array[0..4] of Byte = (0, 2, 0, 2, 0);
  GLYPH_0: array[0..4] of Byte = (7, 5, 5, 5, 7);
  GLYPH_1: array[0..4] of Byte = (2, 6, 2, 2, 7);
  GLYPH_2: array[0..4] of Byte = (7, 1, 7, 4, 7);
  GLYPH_3: array[0..4] of Byte = (7, 1, 7, 1, 7);
  GLYPH_SPACE: array[0..4] of Byte = (0, 0, 0, 0, 0);

  procedure DrawChar(C: Char; X0, Y0: Integer; Color: Byte);
  var
    rr, cc: Integer;
  begin
    case C of
      'S': glyph := GLYPH_S;
      'H': glyph := GLYPH_H;
      'D': glyph := GLYPH_D;
      ':': glyph := GLYPH_COLON;
      '0': glyph := GLYPH_0;
      '1': glyph := GLYPH_1;
      '2': glyph := GLYPH_2;
      '3': glyph := GLYPH_3;
      ' ': glyph := GLYPH_SPACE;
    else
      glyph := GLYPH_SPACE;
    end;
    for rr := 0 to 4 do
    begin
      mask := glyph[rr];
      for cc := 0 to 2 do
      begin
        if (mask and (1 shl (2 - cc))) <> 0 then
          R.FillRect(X0 + cc * 2, Y0 + rr * 2, 2, 2, Color);
      end;
    end;
  end;
begin
  w := R.Surface.Width;
  h := R.Surface.Height;
  FCam.Viewport := S3DRect(0, 0, w, h);
  if FCam.Fov = 0 then
    FCam.Fov := FixedFromInt(w div 2);

  R.Clear(0);
  if FTexOk then
  begin
    FRenderer.SetLighting(FWorld);
    case FShaderMode of
      tmUnlit: BuildTexturedBatch(FCam, FWorld, FTexList, tsUnlit, FBatch);
      tmLambert: BuildTexturedBatch(FCam, FWorld, FTexList, tsLambert, FBatch);
      tmGouraud: BuildTexturedBatch(FCam, FWorld, FTexList, tsGouraud, FBatch);
      tmPhong: BuildTexturedBatch(FCam, FWorld, FTexList, tsPhong, FBatch);
    end;
    PerfMarkBuild;
    PerfMarkRasterStart;
    FRenderer.Draw(R, FBatch);
    PerfMarkRasterEnd;
  end;

  { shader HUD removed }
end;

end.
