unit ScrSolid;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState,
  Render,
  S3DCore,
  S3DWorld,
  S3DAct,
  S3DMesh,
  S3DRas,
  S3DSol,
  S3S_Flat,
  S3S_Unlt,
  RendF3D,
  Math;

type
  TSolidShaderMode = (smUnlit, smLambert, smGouraud, smPhong);

  TSolidScreen = class(TScreen)
  private
    FWorld    : TS3DWorld;
    FCam      : TCamera3D;
    FRenderer : TFill3DRenderer;
    FBatch    : TS3DTriBatch;
    FMesh     : TS3DMesh;
    FShaderMode  : TSolidShaderMode;
    FShaderHeld  : Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Enter; override;
    procedure Leave; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

implementation

constructor TSolidScreen.Create;
begin
  inherited Create;
  FWorld := TS3DWorld.Create;
  FCam := TCamera3D.Create;
  FRenderer := TFill3DRenderer.Create;
  S3DTriBatchInit(FBatch, 64);
  FShaderMode := smLambert;
  FShaderHeld := False;
end;

destructor TSolidScreen.Destroy;
begin
  FRenderer.Free;
  FCam.Free;
  FWorld.Free;
  inherited Destroy;
end;

procedure TSolidScreen.Enter;
var
  obj: TS3DObject;
begin
  S3DMeshInitCube(FMesh, FixedFromInt(200), 14);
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
  FShaderMode := smLambert;
  FShaderHeld := False;

  FCam.Pos := Vec3(FixedFromInt(0), FixedFromInt(200), FixedFromInt(-600));
  FCam.Rot := Vec3(0, 0, 0);
  CameraLookAt(FCam, Vec3(0, 0, 0));
end;

procedure TSolidScreen.Leave;
begin
  FWorld.Clear;
end;

procedure TSolidScreen.Update(const Input: TInpState);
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
        smUnlit: FShaderMode := smLambert;
        smLambert: FShaderMode := smGouraud;
        smGouraud: FShaderMode := smPhong;
        smPhong: FShaderMode := smUnlit;
      end;
      FShaderHeld := True;
    end;
  end
  else
    FShaderHeld := False;

  CameraLookAt(FCam, Vec3(0, 0, 0));
end;

procedure TSolidScreen.RenderBasic2D(const R: IBasic2DRender);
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
  FRenderer.SetLighting(FWorld);
  case FShaderMode of
    smUnlit:
      BuildSolidBatch(FCam, FWorld, FBatch, @S3DShadeUnlit);
    smLambert:
      BuildSolidBatch(FCam, FWorld, FBatch, @S3DShadeFlat);
    smGouraud:
      BuildSolidBatchGouraud(FCam, FWorld, FBatch, @S3DShadeVertexIntensity);
    smPhong:
      BuildSolidBatchPhong(FCam, FWorld, FBatch);
  end;
  FRenderer.Draw(R, FBatch);

  case FShaderMode of
    smUnlit: s := 'SHD:0';
    smLambert: s := 'SHD:1';
    smGouraud: s := 'SHD:2';
    smPhong: s := 'SHD:3';
  end;
  x := 6;
  y := 6;
  for row := 1 to Length(s) do
  begin
    ch := s[row];
    DrawChar(ch, x, y, 15);
    Inc(x, 8);
  end;
end;

end.
