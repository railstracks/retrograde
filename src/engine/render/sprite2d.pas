unit Sprite2D;

{$MODE OBJFPC}

interface

uses
  Render,
  Tex2D,
  SysUtils;

type
  TSpriteAnimation = record
    Name : String;
    Frames : array of TTexture2D;
    FrameTimeMs : Integer;
  end;

  TSprite2D = class
  private
    FAnims   : array of TSpriteAnimation;
    FAnimIndex  : Integer;
    FFrameIndex : Integer;
    FFrameTimer : Integer;
    FX       : Integer;
    FY       : Integer;
    FTransparent : Integer;

    function FindAnimIndex(const Name: String): Integer;
    function GetCurrentTexture: TTexture2D;
  public
    constructor Create(ATexture: TTexture2D);

    procedure AddAnimation(
      const Name: String;
      const Frames: array of TTexture2D;
      FrameTimeMs: Integer
    );
    function SetAnimation(const Name: String): Boolean;
    procedure Update(DeltaMs: Integer);
    procedure Draw(const R: IBasic2DRender);

    property Texture : TTexture2D read GetCurrentTexture;
    property X : Integer read FX write FX;
    property Y : Integer read FY write FY;
    property Transparent : Integer read FTransparent write FTransparent;
  end;

implementation

constructor TSprite2D.Create(ATexture: TTexture2D);
begin
  inherited Create;
  FAnimIndex := -1;
  FFrameIndex := 0;
  FFrameTimer := 0;
  FX := 0;
  FY := 0;
  FTransparent := -1;

  if ATexture <> nil then
    AddAnimation('idle', [ATexture], 0);
end;

function TSprite2D.FindAnimIndex(const Name: String): Integer;
var
  i : Integer;
begin
  for i := 0 to High(FAnims) do
    if SameText(FAnims[i].Name, Name) then
      Exit(i);
  Result := -1;
end;

function TSprite2D.GetCurrentTexture: TTexture2D;
var
  frameCount : Integer;
begin
  Result := nil;
  if (FAnimIndex < 0) or (FAnimIndex > High(FAnims)) then
    Exit;

  frameCount := Length(FAnims[FAnimIndex].Frames);
  if frameCount = 0 then
    Exit;

  if FFrameIndex >= frameCount then
    FFrameIndex := 0;

  Result := FAnims[FAnimIndex].Frames[FFrameIndex];
end;

procedure TSprite2D.AddAnimation(
  const Name: String;
  const Frames: array of TTexture2D;
  FrameTimeMs: Integer
);
var
  idx : Integer;
  i   : Integer;
begin
  idx := FindAnimIndex(Name);
  if idx < 0 then
  begin
    SetLength(FAnims, Length(FAnims) + 1);
    idx := High(FAnims);
  end;

  FAnims[idx].Name := Name;
  SetLength(FAnims[idx].Frames, Length(Frames));
  for i := 0 to High(Frames) do
    FAnims[idx].Frames[i] := Frames[i];
  FAnims[idx].FrameTimeMs := FrameTimeMs;

  if FAnimIndex < 0 then
    FAnimIndex := idx
  else if FAnimIndex = idx then
  begin
    FFrameIndex := 0;
    FFrameTimer := 0;
  end;
end;

function TSprite2D.SetAnimation(const Name: String): Boolean;
var
  idx : Integer;
begin
  idx := FindAnimIndex(Name);
  Result := idx >= 0;
  if not Result then
    Exit;

  if idx <> FAnimIndex then
  begin
    FAnimIndex := idx;
    FFrameIndex := 0;
    FFrameTimer := 0;
  end;
end;

procedure TSprite2D.Update(DeltaMs: Integer);
var
  frameCount : Integer;
  frameTime  : Integer;
begin
  if (FAnimIndex < 0) or (FAnimIndex > High(FAnims)) then
    Exit;

  frameCount := Length(FAnims[FAnimIndex].Frames);
  frameTime := FAnims[FAnimIndex].FrameTimeMs;
  if (frameCount <= 1) or (frameTime <= 0) or (DeltaMs <= 0) then
    Exit;

  Inc(FFrameTimer, DeltaMs);
  while FFrameTimer >= frameTime do
  begin
    Dec(FFrameTimer, frameTime);
    Inc(FFrameIndex);
    if FFrameIndex >= frameCount then
      FFrameIndex := 0;
  end;
end;

procedure TSprite2D.Draw(const R: IBasic2DRender);
var
  raw : TRawSurface;
  tex : TTexture2D;
begin
  if R = nil then
    Exit;

  tex := GetCurrentTexture;
  if tex = nil then
    Exit;

  raw := tex.Raw;
  if FTransparent >= 0 then
    R.BlitTransparent(raw, FX, FY, Byte(FTransparent))
  else
    R.Blit(raw, FX, FY);
end;

end.
