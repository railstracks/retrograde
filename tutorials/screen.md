# Tutorial: Screens

## Goal

Implement a screen that updates state and renders each frame.

## Key APIs

- `TScreen` in `src/engine/core/screen.pas`
- `SetScreen`, `UpdateCurrentScreen`, `RenderCurrentScreen` in `ScrMgr`

## Example

```pascal
type
  TMyScreen = class(TScreen)
  private
    FX: Integer;
  public
    procedure Enter; override;
    procedure Update(const Input: TInpState); override;
    procedure RenderBasic2D(const R: IBasic2DRender); override;
  end;

procedure TMyScreen.Enter;
begin
  FX := 10;
end;

procedure TMyScreen.Update(const Input: TInpState);
begin
  if Input.Buttons[BTN_RIGHT].Pressed then
    Inc(FX);
end;

procedure TMyScreen.RenderBasic2D(const R: IBasic2DRender);
begin
  R.Clear(0);
  R.Rect(FX, 20, 40, 30, 15);
end;
```

## Notes

- Screens never poll hardware; they only read from `TInpState`.
- Render methods are called based on the global render mode set by the app.

