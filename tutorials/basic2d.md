# Tutorial: Basic2D Rendering

## Goal

Draw pixels, lines, and rectangles using the Basic2D renderer.

## Key APIs

- `SetRenderMode(rmBasic2D)` in `ScrMgr`
- `IBasic2DRender` in `Render`

## Example

```pascal
procedure TMyScreen.RenderBasic2D(const R: IBasic2DRender);
begin
  R.Clear(0);
  R.Line(10, 10, 100, 40, 12);
  R.Rect(20, 50, 40, 20, 15);
  R.FillRect(70, 50, 40, 20, 2);
end;
```

## Notes

- Coordinates are 0-based pixels.
- The line routine uses a clipped path and an ASM fast path on DOS.

