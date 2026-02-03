# Input Reference

## Input lifecycle

**Unit:** `src/engine/input/enginp.pas`

```pascal
procedure InputInit;
procedure InputShutdown;
procedure InputPoll(var State: TInpState);
```

### Descriptions
- **InputInit**: Initialize input subsystem for the current platform.
- **InputShutdown**: Cleanup input subsystem.
- **InputPoll**: Update `State` with current input state (buttons, axes).

## Joystick control

**Unit:** `src/engine/input/enginp.pas`

```pascal
procedure SetJoystickAxesEnabled(Enabled: Boolean);
procedure SetJoystickAxisPollInterval(Frames: Integer);
function GetJoystickAxesEnabled: Boolean;
function GetJoystickAxisPollInterval: Integer;
procedure SetJoystickButtonsEnabled(Enabled: Boolean);
function GetJoystickButtonsEnabled: Boolean;
```

### Notes
- Axes polling can be throttled by frames (default is engine-configured).
- Button polling can be disabled independently.

## Input state

**Unit:** `src/engine/input/inpstate.pas`

```pascal
type
  TInpButton = record
    Down     : Boolean;
    Pressed  : Boolean;
    Released : Boolean;
  end;

  TInpAxis = record
    Value  : Integer;
    Delta  : Integer;
    Active : Boolean;
  end;

  TInpState = record
    Buttons: array of TInpButton;
    Axes   : array of TInpAxis;
  end;
```

### Button constants
- Use `BTN_*` constants from `inpstate.pas` (keyboard, arrows, modifiers, alphanumerics).
- Example: `State.Buttons[BTN_LEFT].Pressed`.

### Axis constants
- Use `AXIS_*` constants from `inpstate.pas` (e.g., joystick X/Y).
