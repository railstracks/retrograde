# Tutorial: Input

## Goal

Read buttons and axes using the engine's unified input state.

## Key APIs

- `InputPoll` in `EngInp`
- `TInpState` in `InpState`

## Example (AppMain loop)

```pascal
var
  Input: TInpState;
begin
  repeat
    InputPoll(Input);
    UpdateCurrentScreen(Input);
    RenderCurrentScreen;
    if Input.Buttons[BTN_ESCAPE].Pressed then
      Break;
    Delay(20);
  until False;
end;
```

## Notes

- `InputPoll` fills a snapshot of the current state; it is not called by screens.
- Axis values are raw signed integers (`SmallInt`) and may be sparse on Linux.

