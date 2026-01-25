# Tutorial: App Entry and Configuration

## Goal

Create a new binary and configure render size, DOS video mode, and sound mode before running the engine.

## Key APIs

- `SetBasic2DSize` in `RendCfg`
- `SetBasic2DVideoMode` in `RendCfg`
- `SoundSetMode` in `EngSound`
- `EngineRun` in `Engine`

## Example

```pascal
program MyGame;

{$MODE OBJFPC}

uses
  Engine,
  RendCfg,
  EngSound,
  EngSndTy,
  MyApp;

begin
  SetBasic2DSize(640, 480);
  SetBasic2DVideoMode(vmSVGA); // DOS only; Linux ignores this
  SoundSetMode(smSB16);        // or smSB8, smPCSpeaker, smAuto
  EngineRun(@AppMain);
end.
```

## Notes

- `SoundInit` is called by the engine during startup.
- On Linux, `vmSVGA`/`vmVGA` do not apply; SDL is always used.

