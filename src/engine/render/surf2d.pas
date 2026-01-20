unit Surf2D;

{$MODE OBJFPC}

interface

uses
  Render;

type
  TSurf2D = class
  private
    FWidth  : Integer;
    FHeight : Integer;
    FPixels : PByte;
    FDesc   : TSurfaceDesc;
  public
    constructor Create(AWidth, AHeight: Integer);
    destructor Destroy; override;

    procedure Clear(Color: Byte);

    procedure SetPixel(X, Y: Integer; Color: Byte);
    function  GetPixel(X, Y: Integer): Byte;
    function  Raw: TRawSurface;

    property Width       : Integer read FWidth;
    property Height      : Integer read FHeight;
    property Pixels      : PByte   read FPixels;
    property SurfaceDesc : TSurfaceDesc read FDesc;
  end;

implementation

{ ---------------- Lifecycle ---------------- }

constructor TSurf2D.Create(AWidth, AHeight: Integer);
begin
  inherited Create;

  FWidth  := AWidth;
  FHeight := AHeight;

  GetMem(FPixels, FWidth * FHeight);
  FillChar(FPixels^, FWidth * FHeight, 0);

  FDesc.Width  := FWidth;
  FDesc.Height := FHeight;
end;

destructor TSurf2D.Destroy;
begin
  if Assigned(FPixels) then
    FreeMem(FPixels);
  inherited Destroy;
end;

{ ---------------- Operations ---------------- }

procedure TSurf2D.Clear(Color: Byte);
begin
  FillChar(FPixels^, FWidth * FHeight, Color);
end;

procedure TSurf2D.SetPixel(X, Y: Integer; Color: Byte);
begin
  if (X < 0) or (X >= FWidth) then Exit;
  if (Y < 0) or (Y >= FHeight) then Exit;
  FPixels[Y * FWidth + X] := Color;
end;

function TSurf2D.GetPixel(X, Y: Integer): Byte;
begin
  if (X < 0) or (X >= FWidth) then Exit(0);
  if (Y < 0) or (Y >= FHeight) then Exit(0);
  Result := FPixels[Y * FWidth + X];
end;

function TSurf2D.Raw: TRawSurface;
begin
  Result.Width := FWidth;
  Result.Height := FHeight;
  Result.Stride := FWidth;
  Result.Pixels := FPixels;
end;

end.
