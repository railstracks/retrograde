unit SurfText;

{$MODE OBJFPC}

interface

uses
  Render;

type
  TTextCell = record
    Ch    : Char;
    Color : Byte;
  end;

  TTextSurface = class
  private
    FWidth  : Integer;
    FHeight : Integer;
    FCells  : array of TTextCell;

    function Index(X, Y: Integer): Integer;
  public
    constructor Create(AWidth, AHeight: Integer);
    destructor Destroy; override;

    procedure Clear(Color: Byte);

    procedure SetCell(
      X, Y  : Integer;
      Ch    : Char;
      Color : Byte
    );

    function GetCell(
      X, Y : Integer
    ): TTextCell;

    function Desc: TSurfaceDesc;

    property Width  : Integer read FWidth;
    property Height : Integer read FHeight;
  end;

implementation

{ ---------------- Internal helpers ---------------- }

function TTextSurface.Index(X, Y: Integer): Integer;
begin
  { Convert 1-based external coordinates to 0-based array }
  Result := (Y - 1) * FWidth + (X - 1);
end;

{ ---------------- Lifecycle ---------------- }

constructor TTextSurface.Create(AWidth, AHeight: Integer);
begin
  inherited Create;

  FWidth  := AWidth;
  FHeight := AHeight;

  SetLength(FCells, FWidth * FHeight);
end;

destructor TTextSurface.Destroy;
begin
  FCells := nil;
  inherited Destroy;
end;

{ ---------------- Operations ---------------- }

procedure TTextSurface.Clear(Color: Byte);
var
  i: Integer;
begin
  for i := 0 to High(FCells) do
  begin
    FCells[i].Ch    := ' ';
    FCells[i].Color := Color;
  end;
end;

procedure TTextSurface.SetCell(
  X, Y  : Integer;
  Ch    : Char;
  Color : Byte
);
var
  idx: Integer;
begin
  if (X < 1) or (X > FWidth) or
     (Y < 1) or (Y > FHeight) then
    Exit;

  idx := Index(X, Y);
  FCells[idx].Ch    := Ch;
  FCells[idx].Color := Color;
end;

function TTextSurface.GetCell(
  X, Y : Integer
): TTextCell;
var
  idx: Integer;
begin
  if (X < 1) or (X > FWidth) or
     (Y < 1) or (Y > FHeight) then
  begin
    Result.Ch    := ' ';
    Result.Color := 0;
    Exit;
  end;

  idx := Index(X, Y);
  Result := FCells[idx];
end;

function TTextSurface.Desc: TSurfaceDesc;
begin
  Result.Width  := FWidth;
  Result.Height := FHeight;
end;

end.
