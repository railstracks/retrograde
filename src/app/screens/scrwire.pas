unit ScrWire;

{$MODE OBJFPC}

interface

uses
  Screen,
  EngLog,
  InpState,
  Render,
  SysUtils,
  AppPerf,
  S3DCore,
  S3DWorld,
  S3DAct,
  S3DBat,
  S3DMesh,
  S3DWF,
  RendW3D;

type
  TWireScreen = class(TScreen)
  private
    FWorld    : TS3DWorld;
    FCam      : TCamera3D;
    FRenderer : TWire3DRenderer;
    FBatch    : TS3DLineZBatch;
    FMesh     : TS3DMesh;
    FSphere   : TS3DMesh;
    FWireStats: TS3DWireStats;
    FAngle    : TFixed;
    FLoggedBatch: Boolean;
    FCamAngle : TFixed;
    FTimeBuild: QWord;
    FTimeDraw : QWord;
    FTimeFrame: QWord;
    FFps      : Integer;
    FLastFrameTick: QWord;
    FCollisions: Integer;

    procedure DrawHud(const R: IBasic2DRender);
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Enter; override;
    procedure Leave; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

implementation

const
  WIRE_PROFILER_HUD = False;
  WIRE_FPS_HUD = True;

constructor TWireScreen.Create;
begin
  inherited Create;
  FWorld := TS3DWorld.Create;
  FCam := TCamera3D.Create;
  FRenderer := TWire3DRenderer.Create;
  S3DLineZBatchInit(FBatch, S3DRect(0, 0, 0, 0), 64);
  FAngle := 0;
  FLoggedBatch := False;
  FCamAngle := 0;
  FTimeBuild := 0;
  FTimeDraw := 0;
  FTimeFrame := 0;
  FFps := 0;
  FLastFrameTick := 0;
  FCollisions := 0;
end;

destructor TWireScreen.Destroy;
begin
  FRenderer.Free;
  FCam.Free;
  FWorld.Free;
  inherited Destroy;
end;

procedure TWireScreen.Enter;
var
  obj: TS3DObject;
  sph: TS3DObject;
begin
  S3DMeshInitCube(FMesh, FixedFromInt(200), 14);
  S3DMeshInitSphere(FSphere, FixedFromInt(140), 11);

  FWorld.Clear;
  FWorld.InitObject(obj, @FMesh);
  obj.Pos := Vec3(0, 0, 0);
  obj.Rot := Vec3(0, 0, 0);
  obj.Collidable := True;
  FWorld.AddObject(obj);

  FWorld.InitObject(sph, @FSphere);
  sph.Pos := Vec3(FixedFromInt(260), 0, FixedFromInt(0));
  sph.Rot := Vec3(0, 0, 0);
  sph.Collidable := True;
  FWorld.AddObject(sph);

  FCam.Pos := Vec3(FixedFromInt(0), FixedFromInt(200), FixedFromInt(-600));
  FCam.Rot := Vec3(0, 0, 0);
  CameraLookAt(FCam, Vec3(0, 0, 0));
  FLoggedBatch := False;
  FCamAngle := 0;
end;

procedure TWireScreen.Leave;
begin
  FWorld.Clear;
end;

procedure TWireScreen.Update(const Input: TInpState);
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

  CameraLookAt(FCam, Vec3(0, 0, 0));

  obj := FWorld.GetObject(0);
  FCollisions := Length(obj.Collisions);
end;

procedure TWireScreen.RenderBasic2D(const R: IBasic2DRender);
var
  w, h: Integer;
  i: Integer;
  minX, minY, maxX, maxY: Integer;
  inside: Integer;
  line: TS3DLineZ;
  t0, t1, t2: QWord;
  tFrame, dtFrame: QWord;
begin
  w := R.Surface.Width;
  h := R.Surface.Height;

  FCam.Viewport := S3DRect(0, 0, w, h);
  if FCam.Fov = 0 then
    FCam.Fov := FixedFromInt(w div 2);

  t0 := 0;
  t1 := 0;
  t2 := 0;
  tFrame := GetTickCount64;
  if FLastFrameTick <> 0 then
  begin
    dtFrame := tFrame - FLastFrameTick;
    if dtFrame > 0 then
      FFps := Integer((1000 + (dtFrame div 2)) div dtFrame);
  end;
  FLastFrameTick := tFrame;
  if WIRE_PROFILER_HUD then
    t0 := GetTickCount64;
  R.Clear(0);
  BuildWireBatch(FCam, FWorld, FBatch, FWireStats);
  PerfMarkBuild;
  if WIRE_PROFILER_HUD then
    t1 := GetTickCount64;
  if not FLoggedBatch then
  begin
    LogMsg('ScrWire: batch count=' + IntToStr(FBatch.Count) +
      ' world=' + IntToStr(FWorld.Count) +
      ' verts=' + IntToStr(Length(FMesh.Vertices)) +
      ' edges=' + IntToStr(Length(FMesh.Edges)) +
      ' camPos=(' + IntToStr(FixedToInt(FCam.Pos.X)) + ',' +
      IntToStr(FixedToInt(FCam.Pos.Y)) + ',' +
      IntToStr(FixedToInt(FCam.Pos.Z)) + ')' +
      ' view=' + IntToStr(w) + 'x' + IntToStr(h) +
      ' fov=' + IntToStr(FixedToInt(FCam.Fov)));
    LogMsg('ScrWire: faces=' + IntToStr(FWireStats.FaceCount) +
      ' front=' + IntToStr(FWireStats.FaceFrontCount) +
      ' edges=' + IntToStr(FWireStats.EdgeCount) +
      ' coplanar=' + IntToStr(FWireStats.EdgeCoplanarCount) +
      ' skippedAdj=' + IntToStr(FWireStats.EdgeSkippedAdj) +
      ' projected=' + IntToStr(FWireStats.EdgeProjected) +
      ' skippedProj=' + IntToStr(FWireStats.EdgeSkippedProj));
    if FBatch.Count > 0 then
    begin
      minX := 32767;
      minY := 32767;
      maxX := -32768;
      maxY := -32768;
      inside := 0;
      for i := 0 to FBatch.Count - 1 do
      begin
        line := FBatch.Lines[i];
        if line.X1 < minX then minX := line.X1;
        if line.X2 < minX then minX := line.X2;
        if line.Y1 < minY then minY := line.Y1;
        if line.Y2 < minY then minY := line.Y2;
        if line.X1 > maxX then maxX := line.X1;
        if line.X2 > maxX then maxX := line.X2;
        if line.Y1 > maxY then maxY := line.Y1;
        if line.Y2 > maxY then maxY := line.Y2;
        if (line.X1 >= 0) and (line.X1 < w) and (line.Y1 >= 0) and (line.Y1 < h) then
          Inc(inside);
        if (line.X2 >= 0) and (line.X2 < w) and (line.Y2 >= 0) and (line.Y2 < h) then
          Inc(inside);
      end;
      line := FBatch.Lines[0];
      LogMsg('ScrWire: bounds x=' + IntToStr(minX) + '..' + IntToStr(maxX) +
        ' y=' + IntToStr(minY) + '..' + IntToStr(maxY) +
        ' insidePts=' + IntToStr(inside));
      LogMsg('ScrWire: line0 (' + IntToStr(line.X1) + ',' + IntToStr(line.Y1) + ')-(' +
        IntToStr(line.X2) + ',' + IntToStr(line.Y2) + ') z=(' +
        IntToStr(FixedToInt(line.Z1)) + ',' + IntToStr(FixedToInt(line.Z2)) + ')');
    end
    else
      LogMsg('ScrWire: batch empty');
    FLoggedBatch := True;
  end;
  PerfMarkRasterStart;
  FRenderer.Draw(R, FBatch);
  PerfMarkRasterEnd;
  if WIRE_PROFILER_HUD then
  begin
    t2 := GetTickCount64;
    FTimeBuild := t1 - t0;
    FTimeDraw := t2 - t1;
    FTimeFrame := t2 - t0;
  end;
  if WIRE_PROFILER_HUD or WIRE_FPS_HUD then
    DrawHud(R);
end;

procedure TWireScreen.DrawHud(const R: IBasic2DRender);
const
  FONT_W = 3;
  FONT_H = 5;
  SCALE  = 2;
type
  TGlyph = array[0..FONT_H - 1] of Byte;
const
  GLYPH_0 : TGlyph = (7, 5, 5, 5, 7);
  GLYPH_1 : TGlyph = (2, 6, 2, 2, 7);
  GLYPH_2 : TGlyph = (7, 1, 7, 4, 7);
  GLYPH_3 : TGlyph = (7, 1, 7, 1, 7);
  GLYPH_4 : TGlyph = (5, 5, 7, 1, 1);
  GLYPH_5 : TGlyph = (7, 4, 7, 1, 7);
  GLYPH_6 : TGlyph = (7, 4, 7, 5, 7);
  GLYPH_7 : TGlyph = (7, 1, 2, 2, 2);
  GLYPH_8 : TGlyph = (7, 5, 7, 5, 7);
  GLYPH_9 : TGlyph = (7, 5, 7, 1, 7);
  GLYPH_B : TGlyph = (6, 5, 6, 5, 6);
  GLYPH_C : TGlyph = (7, 4, 4, 4, 7);
  GLYPH_D : TGlyph = (6, 5, 5, 5, 6);
  GLYPH_F : TGlyph = (7, 4, 6, 4, 4);
  GLYPH_L : TGlyph = (4, 4, 4, 4, 7);
  GLYPH_O : TGlyph = (7, 5, 5, 5, 7);
  GLYPH_P : TGlyph = (7, 5, 7, 4, 4);
  GLYPH_S : TGlyph = (7, 4, 7, 1, 7);
  GLYPH_COLON : TGlyph = (0, 2, 0, 2, 0);
  GLYPH_SPACE : TGlyph = (0, 0, 0, 0, 0);
var
  x, y, row, col: Integer;
  s: String;
  ch: Char;

  procedure DrawChar(GlyphChar: Char; X0, Y0: Integer; Color: Byte);
  var
    rr, cc: Integer;
    mask: Byte;
    glyph: TGlyph;
  begin
    case Ord(GlyphChar) of
      Ord('0'): glyph := GLYPH_0;
      Ord('1'): glyph := GLYPH_1;
      Ord('2'): glyph := GLYPH_2;
      Ord('3'): glyph := GLYPH_3;
      Ord('4'): glyph := GLYPH_4;
      Ord('5'): glyph := GLYPH_5;
      Ord('6'): glyph := GLYPH_6;
      Ord('7'): glyph := GLYPH_7;
      Ord('8'): glyph := GLYPH_8;
      Ord('9'): glyph := GLYPH_9;
      Ord('B'): glyph := GLYPH_B;
      Ord('C'): glyph := GLYPH_C;
      Ord('D'): glyph := GLYPH_D;
      Ord('F'): glyph := GLYPH_F;
      Ord('L'): glyph := GLYPH_L;
      Ord('O'): glyph := GLYPH_O;
      Ord('P'): glyph := GLYPH_P;
      Ord('S'): glyph := GLYPH_S;
      Ord(':'): glyph := GLYPH_COLON;
      Ord(' '): glyph := GLYPH_SPACE;
    else
      glyph := GLYPH_SPACE;
    end;
    for rr := 0 to FONT_H - 1 do
    begin
      mask := glyph[rr];
      for cc := 0 to FONT_W - 1 do
      begin
        if (mask and (1 shl (FONT_W - 1 - cc))) <> 0 then
          R.FillRect(X0 + cc * SCALE, Y0 + rr * SCALE, SCALE, SCALE, Color);
      end;
    end;
  end;
begin
  s := 'FPS:' + IntToStr(FFps) + ' COL:' + IntToStr(FCollisions);
  if WIRE_PROFILER_HUD then
    s := s + ' B:' + IntToStr(FTimeBuild) + ' D:' + IntToStr(FTimeDraw) +
      ' F:' + IntToStr(FTimeFrame);
  x := 6;
  y := 6;
  for row := 1 to Length(s) do
  begin
    ch := s[row];
    DrawChar(UpCase(ch), x, y, 15);
    Inc(x, (FONT_W + 1) * SCALE);
  end;
end;

end.
