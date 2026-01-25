# Tutorial: Text Rendering

## Goal

Render simple text and characters using the text pipeline.

## Key APIs

- `SetRenderMode(rmText)` in `ScrMgr`
- `ITextRender.DrawString` in `Render`

## Example

```pascal
procedure TMyScreen.RenderText(const R: ITextRender);
begin
  R.Clear(0);
  R.DrawString(2, 2, 'Hello, Retrograde', 15);
end;
```

## Notes

- Text coordinates are 1-based in the underlying `TTextSurface`.
- The backend is initialized once when the first text screen renders.

