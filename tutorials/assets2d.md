# Tutorial: PCX Textures and Sprites

## Goal

Load PCX textures, draw them, and animate a sprite.

## Key APIs

- `LoadPCXTexture` in `PCX`
- `TTexture2D` in `Tex2D`
- `TSprite2D` in `Sprite2D`
- `IBasic2DRender.Blit` and `BlitTransparent`

## Example

```pascal
var
  Tex: TTexture2D;
  TransIdx: Integer;
  Sprite: TSprite2D;
begin
  if LoadPCXTexture('assets/pcx/ball.pcx', $FF00FF, Tex, TransIdx) then
  begin
    Sprite := TSprite2D.Create(Tex);
    Sprite.Transparent := TransIdx;
    Sprite.X := 100;
    Sprite.Y := 80;
  end;
end;
```

## Animation

```pascal
Sprite.AddAnimation('idle2', [Tex2, Tex3], 120);
Sprite.SetAnimation('idle2');
Sprite.Update(DeltaMs);
Sprite.Draw(R);
```

## Notes

- PCX textures are mapped to the shared VGA 256 palette.
- Transparency uses a color key (e.g., `$FF00FF`) mapped to a palette index.

