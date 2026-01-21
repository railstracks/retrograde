# Retrograde Engine Architecture

This document is the deep technical reference for Retrograde's current and planned architecture. It is intended for Codex agents and maintainers.

## Overview

Retrograde is a small, explicit, retro-style engine with two active render pipelines (text and Basic2D) and a single screen-driven main loop. It targets DOS (GO32V2) and Linux, with platform differences isolated behind backends and input layers. The application sets a global render mode; the screen manager dispatches rendering through that mode for the duration of the run.

## Line Index

- Overview: 5
- Repository map: 27
- Entry points and lifecycle: 41
- Engine state: 61
- Logging: 73
- Sound system: 78
- Screen system: 96
- Rendering system: 115
- Input system: 190
- Platform layer: 222
- Application screens: 229
- Runtime flow (current): 242
- Known limitations: 258
- Planned architecture: 265
- Extension guidelines: 279

## Repository map

```
src/
  app/
    bin/          Application entry points / binaries
    *.pas         Screens and application logic
  engine/
    core/         Engine lifecycle, screens, screen manager
    input/        Unified input state and platform backends
    platform/     OS abstraction and platform identity
    render/       Rendering interfaces, surfaces, renderers, backends
```

## Entry points and lifecycle

- `src/app/bin/game.pas` is the main 2D demo entry. It calls `EngineRun(@AppMain)`.
- `src/app/bin/wire3d.pas` is the wireframe spike entry. It calls `EngineRun(@AppWire)`.
- `src/engine/core/engine.pas` orchestrates engine init, pipeline creation, and shutdown.
- `src/engine/render/rendcfg.pas` holds the global Basic2D surface size; the app sets it before `EngineRun`.
- The demo app sets `SetBasic2DSize(640, 480)` in `src/app/bin/game.pas`.

Current lifecycle in `EngineRun`:

1. `PlatformInit` and `InputInit`.
2. Create text surface/renderer/backend and register them with the screen manager.
3. Create Basic2D surface/renderer and select a backend based on platform and availability.
4. Run the app entry point (`AppMain`), which calls `SetRenderMode` before creating screens.
5. Shutdown backends and free surfaces, then shutdown input and platform.

Notes:
- Both pipelines are constructed up front, even though only one is active at a time.
- Backends are explicitly initialized by the screen manager when a screen becomes active.

## Engine state

- `src/engine/core/engstate.pas` provides a global hash-based state registry.
- State is stored as named objects in a `TFPHashObjectList`.
- String helpers store values like:
  - `VIDEOMODE` (e.g., `320x200x8`)
  - `VIDEOMODE_W`, `VIDEOMODE_H`, `VIDEOMODE_BPP`
  - `SVGA_AVAILABLE` (1/0)
  - `SVGA_ACTIVE` (1/0)
  - `VBE_OK`, `VBE_VERSION`
  - `VBE_MODE_0100`, `VBE_MODE_0101`

## Logging

- `src/engine/core/englog.pas` provides minimal runtime logging for DOS debugging.
- Avoid logging during video mode transitions; excessive mode switches can corrupt log output.

## Sound system

- `src/engine/core/engsound.pas` is the facade; it exports `TSound`/`TSoundMode` and routes calls to the active backend.
- Shared types live in `src/engine/core/engsndty.pas`.
- SDL backend: `src/engine/core/engsndsd.pas` (Linux), using `SDL_LoadWAV` and queued playback.
- DOS backends: `src/engine/core/engsndsb.pas` (Sound Blaster mixer) with thin wrappers:
  - `src/engine/core/engsnd16.pas` for SB16.
  - `src/engine/core/engsnds8.pas` for SB8.
  - `src/engine/core/engsndpc.pas` for PC speaker (stub).
- `SoundSetMode` selects `smSB16`, `smSB8`, or `smPCSpeaker` before `EngineRun`; `SoundGetMode` exposes the active mode. `smAuto` on DOS attempts SB16 → SB8 → PC speaker.
- DOS uses a software mixer at 22.05 kHz, mono:
  - SB8 uses 8-bit auto-init DMA (`D` channel).
  - SB16 uses 16-bit auto-init DMA (`H` channel) with signed 16-bit samples.
  - PC speaker mode is stubbed.
- DOS sound reads `BLASTER` (defaults `A220 I7 D1`).
- `SoundUpdate` tracks IRQ stalls and can restart DMA if IRQs stop advancing; this avoids silent playback after bursts.
- Debug toggles live in `engsndsb.pas` (`SOUND_DEBUG_DMA`, `SOUND_DEBUG_AUDIO`, `SOUND_DEBUG_TEST_TONE`) and should remain off in normal runs; never log from the IRQ handler.

## Screen system

### Base screen

- `src/engine/core/screen.pas` defines `TScreen` with virtual hooks:
  - `Enter`, `Leave`, `Update`
  - `RenderText` and `RenderBasic2D`
- Screens no longer choose a render mode; the app sets one global mode for the run.

### Screen manager

- `src/engine/core/scrmgr.pas` owns the active screen, renderer/backend references, and the global render mode.
- `SetRenderMode` initializes the selected backend once at app startup.
- `SetScreen` only manages screen lifetime (`Leave`/`Enter`) and does not touch video modes.
- `RenderCurrentScreen` calls the render hook for the active global mode, then presents via that backend.

Critical rule:
- Video backends are initialized once per run and are not tied to screen transitions.

## Rendering system

### Interfaces and modes

- `src/engine/render/render.pas` defines:
  - `TRenderMode` (`rmText`, `rmBasic2D`)
  - `ITextRender` and `IBasic2DRender`
  - `IRenderBackend`
  - `TSurfaceDesc`
  - `TRawSurface` for lightweight blitting
- `src/engine/render/rendcfg.pas` configures Basic2D:
  - `SetBasic2DSize` for surface dimensions.
  - `SetBasic2DVideoMode` for DOS mode selection (`vmAuto`, `vmSVGA`, `vmVGA`, `vmEGA`, `vmCGA`).
  - EGA/CGA backends are not implemented yet; these currently map to VGA.

Screen-to-hardware flow:

```
Screen -> Renderer -> Surface -> Backend -> Hardware/OS
```

### Text pipeline

- Surface: `src/engine/render/surftext.pas` (`TTextSurface`)
  - 1-based coordinates for `SetCell` and `GetCell`
  - Stores a grid of `(Char, Color)` cells
- Renderer: `src/engine/render/rendtext.pas` (`TTextRenderer`)
  - Thin wrapper that writes to `TTextSurface`
- Backend: `src/engine/render/backtext.pas` (`TTextBackend`)
  - DOS: CRT output
  - Linux: ANSI escapes
  - Responsible for cursor hide/show and screen clearing

### Basic2D pipeline

- Surface: `src/engine/render/surf2d.pas` (`TSurf2D`)
  - 0-based pixel coordinates
  - Linear 8-bit framebuffer (`PByte`)
- Renderer: `src/engine/render/rend2d.pas` (`TBasic2DRenderer`)
  - Implements pixels, lines, rects, fill rects
  - Adds `Blit`, `BlitTransparent`, and `Tile`
- Backend: `src/engine/render/backvga.pas` (`TVGABackend`)
  - DOS Mode 13h
  - Copies the surface to VGA memory
- Backend: `src/engine/render/backsvga.pas` (`TSVGABackend`)
  - VBE mode 640x480x8 preferred, 640x400x8 fallback
  - 2x upscale from 320x200 when using the default surface; scale=1 when the surface matches the mode
  - VBE calls use a persistent DOS buffer (`global_dos_alloc`) via `EnsureVbeDosBuffer`
  - `Registers` is zeroed before every BIOS interrupt
- Backend: `src/engine/render/backsdl.pas` (`TSDLBackend`)
  - SDL2 window + streaming texture
  - Palette-expanded from the 8-bit surface
- Palette: `src/engine/render/palette.pas`
  - Shared VGA 256-color palette (6-bit DAC + ARGB conversion)
- Textures and sprites:
  - `src/engine/render/tex2d.pas` (`TTexture2D`)
  - `src/engine/render/pcx.pas` (8-bit PCX loader, palette-mapped to VGA 256)
  - `src/engine/render/sprite2d.pas` (`TSprite2D` with optional transparent keying and named animations)
- Experimental wireframe spike (not yet integrated into the main render mode):
  - `src/engine/core/math3d.pas` (fixed-point Vec3/Mat3/Mat4 helpers)
  - `src/engine/core/world3d.pas` + `src/engine/core/wiremesh.pas`
  - `src/engine/core/cam3d.pas` + `src/engine/core/wirebat.pas`
  - `src/engine/render/rendw3d.pas` (line renderer using Basic2D)
  - `src/app/scrwire.pas` + `src/app/wireapp.pas`

Protected-mode VGA detail:
- In GO32V2, VGA memory cannot be accessed via a normal pointer. `TVGABackend` uses an absolute segment mapping at `$A000:0000`.

### Backend selection

- DOS: Basic2D uses SVGA if available, otherwise VGA.
- Linux: Basic2D uses the SDL backend.
- If SVGA init fails at runtime, the backend falls back to VGA.
- SDL backend + SDL keyboard input are compiled when `USE_SDL` is defined (see `compile.sh`).

## Input system

### Unified input state

- `src/engine/input/inpstate.pas` defines `TInpState`:
  - `AxisCount`, `ButtonCount`
  - Fixed-size arrays for axes and buttons
  - Engine button constants: `BTN_UP`, `BTN_DOWN`, `BTN_LEFT`, `BTN_RIGHT`, `BTN_ENTER`, `BTN_ESCAPE`

### Engine input orchestration

- `src/engine/input/enginp.pas` owns the single persistent `CurrentState`.
- `InputPoll`:
  1. Polls platform joystick backend (DOS or Linux).
  2. Polls keyboard backend.
  3. Maps keyboard keys to engine buttons without wiping other input state.

### Keyboard input

- `src/engine/input/inpkey.pas` provides per-frame key state.
- DOS: uses CRT `KeyPressed` and `ReadKey`.
- Linux: uses `src/engine/input/inpkeysdl.pas` when SDL is enabled, otherwise `src/engine/input/inpkeyli.pas`.

### Joystick input

- Linux: `src/engine/input/inplinux.pas`
  - Reads `/dev/input/js0` in non-blocking mode
  - Event-driven updates (axis values update only on driver events)
- DOS: `src/engine/input/inpdos.pas`
  - Gameport polling at `$201`
  - Reads axes by timing charge decay

## Platform layer

- `src/engine/platform/engplat.pas` is minimal today:
  - `PlatformInit`, `PlatformShutdown`, `PlatformName`
  - Intended to host platform-wide setup (terminal/video modes, later)
- `src/engine/platform/sdlcore.pas` centralizes SDL init/shutdown with ref-counting for input + rendering.

## Application screens

- `src/app/helloapp.pas` sets up the main loop and screen switching:
  - Left/Right arrows cycle screens
  - Uses edge-triggered input for switching
- `src/app/wireapp.pas` runs the wireframe spike binary with a single screen.
- `src/app/scrcalib.pas` is a Basic2D calibration UI:
  - Axis focus and calibration tracking in Basic2D
  - Slider bars with focal markers for axis values
- `src/app/scrdem2d.pas` demonstrates Basic2D rendering:
  - Tileable PCX background, sprite blit, crosshair, and overlay
- `src/app/scrwire.pas` demonstrates the wireframe spike (camera + line batch + Basic2D line draw).

## Runtime flow (current)

```
AppMain loop
  SetRenderMode(...)
  SetScreen(...)
  InputPoll
  UpdateCurrentScreen(Input)
  RenderCurrentScreen
  Delay(20)
```

Notes:
- Screen switching happens inside `AppMain` based on edge-triggered key input.
- Backends are initialized once when the global render mode is set; screen transitions do not change video modes.

## Known limitations

- VGA palette control is fixed to the shared VGA-256 palette (not yet configurable).
- Vsync wait is not yet implemented (`$3DA` polling).
- DOSBox 0.74 is unstable with protected-mode VBE probing; prefer DOSBox-X/Recalbox or force VGA.
- DOS build copies use 8.3 filenames; keep unit filenames short (e.g., `rendcfg.pas`).

## Planned architecture

Near-term:
- Add vsync wait using `$3DA`.

Mid-term:
- Tilemaps.
- UI widgets.

Long-term:
- Full software 3D / wireframe mode.
- Higher-level game framework layer.
- Resource management.

## Extension guidelines

- New screens should be backend-agnostic and declare `RenderMode` only.
- New renderers should operate on surfaces; backends should be the only code touching hardware or OS-specific APIs.
- If you add a new backend or render mode, update `README.md`, this file, and `handoff.md`.
