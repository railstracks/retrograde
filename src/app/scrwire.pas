unit ScrWire;

{$MODE OBJFPC}

interface

uses
  Screen,
  InpState,
  Render,
  Math3D,
  World3D,
  WireBat,
  WireMesh,
  Cam3D,
  RendW3D;

type
  TWireScreen = class(TScreen)
  private
    FWorld    : TWorld3D;
    FCam      : TCamera3D;
    FRenderer : TWire3DRenderer;
    FBatch    : TWireBatch;
    FMesh     : TWireMesh;
    FAngle    : TFixed;
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Enter; override;
    procedure Leave; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

implementation

constructor TWireScreen.Create;
begin
  inherited Create;
  FWorld := TWorld3D.Create;
  FCam := TCamera3D.Create;
  FRenderer := TWire3DRenderer.Create;
  WireBatchInit(FBatch, WireRect(0, 0, 0, 0), 64);
  FAngle := 0;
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
  obj: TWorldObject;
begin
  WireMeshInitCube(FMesh, FixedFromInt(200), 14);

  obj.Pos := Vec3(0, 0, FixedFromInt(600));
  obj.Rot := Vec3(0, 0, 0);
  obj.Mesh := @FMesh;
  FWorld.Clear;
  FWorld.AddObject(obj);
end;

procedure TWireScreen.Leave;
begin
  FWorld.Clear;
end;

procedure TWireScreen.Update(const Input: TInpState);
var
  obj: TWorldObject;
begin
  FAngle := FAngle + FixedFromFloat(0.03);
  obj := FWorld.GetObject(0);
  obj.Rot.Y := FAngle;
  FWorld.SetObject(0, obj);
end;

procedure TWireScreen.RenderBasic2D(const R: IBasic2DRender);
var
  w, h: Integer;
begin
  w := R.Surface.Width;
  h := R.Surface.Height;

  FCam.Viewport := WireRect(0, 0, w, h);
  if FCam.Fov = 0 then
    FCam.Fov := FixedFromInt(w div 2);

  R.Clear(0);
  FCam.BuildBatch(FWorld, FBatch);
  FRenderer.Draw(R, FBatch);
end;

end.
