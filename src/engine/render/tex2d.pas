unit Tex2D;

{$MODE OBJFPC}

interface

uses
  Render;

type
  TTexture2D = class
  private
    FWidth  : Integer;
    FHeight : Integer;
    FPixels : PByte;
  public
    constructor Create(AWidth, AHeight: Integer);
    destructor Destroy; override;

    function Raw: TRawSurface;

    property Width  : Integer read FWidth;
    property Height : Integer read FHeight;
    property Pixels : PByte read FPixels;
  end;

implementation

constructor TTexture2D.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;

  GetMem(FPixels, FWidth * FHeight);
  FillChar(FPixels^, FWidth * FHeight, 0);
end;

destructor TTexture2D.Destroy;
begin
  if Assigned(FPixels) then
    FreeMem(FPixels);
  inherited Destroy;
end;

function TTexture2D.Raw: TRawSurface;
begin
  Result.Width := FWidth;
  Result.Height := FHeight;
  Result.Stride := FWidth;
  Result.Pixels := FPixels;
end;

end.
