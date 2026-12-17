# Retrograde Engine Architecture

This document is the deep technical reference for Retrograde's current and planned architecture. It is intended for Codex agents and maintainers.

## Overview

Retrograde is a small, explicit, retro-style engine with two active render pipelines (text and Basic2D) and a single screen-driven main loop. It targets DOS (GO32V2) and Linux, with platform differences isolated behind backends and input layers. The application sets a global render mode; the screen manager dispatches rendering through that mode for the duration of the run.

## Documentation

- `tutorials.md` provides an index of engine tutorials.
- Each tutorial lives in `tutorials/*.md`.
- `demos.md` provides an index of runnable demos and shared screens.
- Each demo or screen note lives in `demos/*.md`.

## Line Index

- Overview: 5
- Documentation: 9
- Repository map: 35
- Entry points and lifecycle: 51
- Engine state: 77
- Logging: 89
- Sound system: 94
- Screen system: 117
- Rendering system: 136
- Input system: 241
- Platform layer: 281
- Application screens: 288
- Runtime flow (current): 307
- Known limitations: 325
- Planned architecture: 332
- Extension guidelines: 349

## Repository map

```
src/
  app/
    bin/          Application entry points / binaries
    *.pas         Application entry logic
    screens/      Screen implementations
    actors/       Actor implementations (future)
  engine/
    core/         Engine lifecycle, screens, screen manager
    input/        Unified input state and platform backends
    platform/     OS abstraction and platform identity
    render/       Rendering interfaces, surfaces, renderers, backends
```

## Entry points and lifecycle

- `src/app/bin/svga2d.pas` is the main SVGA demo entry. It calls `EngineRun(@AppSVGA)`.
- `src/app/bin/wire3d.pas` is the wireframe spike entry. It calls `EngineRun(@AppWire)`.
- `src/app/bin/solid3d.pas` is the solid 3D spike entry. It calls `EngineRun(@AppSolid)`.
- `src/app/bin/tex3d.pas` is the textured 3D spike entry. It calls `EngineRun(@AppTex)`.
- `src/app/bin/cga2d.pas` is the CGA Basic2D test entry. It calls `EngineRun(@AppCGA)`.
- `src/app/bin/ega2d.pas` is the EGA Basic2D test entry. It calls `EngineRun(@AppEGA)`.
- `src/app/bin/vga2d.pas` is the VGA Basic2D test entry. It calls `EngineRun(@AppVGA)`.
- `src/app/bin/pcsdemo.pas` is the PC speaker text demo entry. It calls `EngineRun(@AppPCS)`.
- `src/engine/core/engine.pas` orchestrates engine init, pipeline creation, and shutdown.
- `src/engine/render/rendcfg.pas` holds the global Basic2D surface size; the app sets it before `EngineRun`.
- The SVGA demo sets `SetBasic2DSize(640, 480)` in `src/app/bin/svga2d.pas`.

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
  - `src/engine/core/engsndpc.pas` for PC speaker (PIT channel 2).
- `src/engine/core/engmidi.pas` is the MIDI facade; shared types live in `src/engine/core/engmidty.pas`.
- DOS MIDI backend: `src/engine/core/engmidid.pas` (MPU-401 UART at `0x330`; status bits 6 (DRR) and 7 (DSR) are active low; with no ACK to `FFh` it resets once more, then enters UART mode only if the port looks like an idle MPU-401); Linux stub: `src/engine/core/engmidil.pas`.
- `ScrMgr.UpdateCurrentScreen` calls `MidiUpdate` every frame.
- `SoundSetMode` selects `smSB16`, `smSB8`, or `smPCSpeaker` before `EngineRun`; `SoundGetMode` exposes the active mode. `smAuto` on DOS attempts SB16 → SB8 → PC speaker.
- If `SoundSetMode` is not called, the default is `smNone` and the sound stack is not initialized.
- PC speaker uses `.pcs` tone lists loaded with `SoundLoadPcs` (binary event sequence).
- DOS uses a software mixer at 22.05 kHz, mono:
  - SB8 uses 8-bit auto-init DMA (`D` channel).
  - SB16 uses 16-bit auto-init DMA (`H` channel) with signed 16-bit samples.
  - PC speaker uses PIT channel 2 tone lists loaded from `.pcs`.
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
  - `IRaw2DRender` for exposing raw 8-bit surfaces to optimized render paths
  - `IRenderBackend`
  - `TSurfaceDesc`
  - `TRawSurface` for lightweight blitting
- `src/engine/render/rendcfg.pas` configures Basic2D:
  - `SetBasic2DSize` for surface dimensions.
- `SetBasic2DVideoMode` for DOS mode selection (`vmAuto`, `vmSVGA`, `vmVGA`, `vmEGA`, `vmCGA`).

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
  - Copies the surface to VGA memory (bulk `Move` for full-frame blits)
- Backend: `src/engine/render/backsvga.pas` (`TSVGABackend`)
  - VBE mode 640x480x8 preferred, 640x400x8 fallback
  - 2x upscale from 320x200 when using the default surface; scale=1 when the surface matches the mode
  - VBE calls use a persistent DOS buffer (`global_dos_alloc`) via `EnsureVbeDosBuffer`
  - `Registers` is zeroed before every BIOS interrupt
  - Bank switching in `WriteVRAM` caches the last bank to avoid redundant `VbeSetBank` calls, and passes 4F05h the window position in units of `WinGranularity`
- Backend: `src/engine/render/backcga.pas` (`TCGABackend`)
  - DOS Mode 04h, 320x200x2 (4-color)
  - CGA palette set to cyan/magenta/white (bright)
- Backend: `src/engine/render/backega.pas` (`TEGABackend`)
  - DOS Mode 0Dh, 320x200x4 (16-color)
  - EGA palette mapped to base 16 colors
- Backend: `src/engine/render/backsdl.pas` (`TSDLBackend`)
  - SDL2 window + streaming texture
  - Palette-expanded from the 8-bit surface
- Palette: `src/engine/render/palette.pas`
  - Shared VGA 256-color palette (6-bit DAC + ARGB conversion)
- Textures and sprites:
  - `src/engine/render/tex2d.pas` (`TTexture2D`)
  - `src/engine/render/pcx.pas` (8-bit PCX loader, palette-mapped to VGA 256)
  - `src/engine/render/sprite2d.pas` (`TSprite2D` with optional transparent keying and named animations)
- Software 3D pipeline (wireframe/solid/textured; not yet integrated into the main render mode):
  - `src/engine/core/s3dcore.pas` (fixed-point Vec3/Mat3/Mat4 helpers + camera)
  - `src/engine/core/s3dworld.pas` + `src/engine/core/s3dmesh.pas`
    - `TS3DWorld` stores ambient/directional lights for flat shading
  - `src/engine/core/s3dact.pas` for movement helpers (local axes) and swept-AABB motion
  - `TS3DObject` includes collision state and callbacks; collision meshes default to the render mesh
  - `S3DMeshBounds` provides local AABB bounds; `S3DMeshInitSphere` adds a simple sphere primitive
  - `src/engine/core/s3shade.pas` defines the shader function type
  - `src/engine/core/s3s_flat.pas` implements flat Lambert shading (ambient + directional + point + palette ramp)
  - `src/engine/core/s3s_unlt.pas` implements unlit shading (mesh color only)
- `src/engine/core/s3dsol.pas` builds triangle batches for solid rendering and calls the active shader
- `src/engine/core/s3dras.pas` uses a stamped Z-buffer clear (lazy clear per frame) to avoid full-frame fills
  - `src/engine/render/spanasm.pas` provides GO32V2 ASM span loops for Z+fill/blit/shade ramp
  - `src/engine/core/s3dtex.pas` builds textured triangle batches with UVs and lighting modes
  - `src/engine/render/rendf3d.pas` fills flat-colored triangles with Z testing
    - `TS3DMesh` carries triangle faces and edge→face adjacency for wire culling.
  - `src/engine/render/rendt3d.pas` fills textured triangles with UV sampling and lighting
  - `src/engine/core/s3dras.pas` (software Z-buffer and triangle depth fill; used by solid modes later)
  - `src/engine/core/s3dwf.pas` + `src/engine/core/s3dbat.pas`
    - `BuildWireBatch` emits line batches only when any adjacent face is front-facing.
    - Per-frame vertex projection cache avoids per-edge projection work.
  - `src/engine/render/rendw3d.pas` (line renderer using Basic2D; octant-batched lines via `LineAsm` on DOS)
  - `src/engine/render/lineasm.pas` (GO32V2 line rasterizer with octant-specific loops)
  - `src/app/screens/scrwire.pas` + `src/app/wireapp.pas` (wireframe camera + line batch draw)
  - `src/app/screens/scrsolid.pas` + `src/app/solidapp.pas` (solid fill demo)
  - `src/app/screens/scrtex.pas` + `src/app/texapp.pas` (textured demo)

Protected-mode VGA detail:
- In GO32V2, VGA memory cannot be accessed via a normal pointer. `TVGABackend` uses an absolute segment mapping at `$A000:0000`.

### Backend selection

- DOS: Basic2D uses SVGA if available, otherwise VGA.
- DOS: `vmCGA` forces the CGA backend (Mode 04h).
- DOS: `vmEGA` forces the EGA backend (Mode 0Dh).
- Linux: Basic2D uses the SDL backend.
- If SVGA init fails at runtime, the backend falls back to VGA.
- SDL backend + SDL keyboard input are compiled when `USE_SDL` is defined (see `compile.sh`).
- DOS backends can wait for vertical retrace in `Present`; toggle with `SetBasic2DVSyncEnabled` (default on).

## Input system

### Unified input state

- `src/engine/input/inpstate.pas` defines `TInpState`:
  - `AxisCount`, `ButtonCount`
  - Fixed-size arrays for axes and buttons
  - Engine button constants cover arrows, enter/escape, digits, letters, punctuation, modifiers, and function keys

### Engine input orchestration

- `src/engine/input/enginp.pas` owns the single persistent `CurrentState`.
- `InputPoll`:
  1. Polls platform joystick backend (DOS or Linux).
  2. Polls keyboard backend.
  3. Maps keyboard keys to engine buttons without wiping other input state.
- Joystick axes can be throttled or disabled:
  - `SetJoystickAxesEnabled(Enabled)`
  - `SetJoystickAxisPollInterval(Frames)` (defaults to 5)
- Joystick buttons can be disabled:
  - `SetJoystickButtonsEnabled(Enabled)`
  - Buttons are still mapped from keyboard input even when joystick buttons are disabled.
- Defaults are applied in `InputInit` unless overridden before the first poll.

### Keyboard input

- `src/engine/input/inpkey.pas` provides per-frame key state.
- DOS: uses CRT `KeyPressed` and `ReadKey` (Ctrl/Shift/Alt read from BIOS flags).
- Linux: uses `src/engine/input/inpkeysdl.pas` when SDL is enabled, otherwise `src/engine/input/inpkeyli.pas`.
- SDL keyboard mapping includes function keys and modifiers; terminal input cannot report standalone modifiers.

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

- `src/app/svgaapp.pas` sets up the main loop and screen switching:
  - Left/Right arrows cycle screens
  - Uses edge-triggered input for switching
- `src/app/cgaapp.pas`, `src/app/egaapp.pas`, and `src/app/vgaapp.pas` run a single Basic2D demo screen.
- `src/app/wireapp.pas` runs the wireframe spike binary with a single screen.
- `src/app/solidapp.pas` runs the solid 3D demo.
- `src/app/texapp.pas` runs the textured 3D demo.
- `src/app/screens/scrcalib.pas` is a Basic2D calibration UI:
  - Axis focus and calibration tracking in Basic2D
  - Slider bars with focal markers for axis values
- `src/app/screens/scrdem2d.pas` demonstrates Basic2D rendering:
  - Tileable PCX background, sprite blit, crosshair, and overlay
- `src/app/screens/scrwire.pas` demonstrates the wireframe spike (camera + line batch + Basic2D line draw).
- `src/app/screens/scrsolid.pas` demonstrates the solid fill pipeline (tri batches + Z).
- `src/app/screens/scrtex.pas` demonstrates the textured pipeline (UVs + textured raster).
- `src/app/screens/scrpcs.pas` demonstrates the PC speaker text demo.

## Runtime flow (current)

```
AppMain loop
  SetRenderMode(...)
  SetScreen(...)
  FrameLimiterStart(...)
  InputPoll
  UpdateCurrentScreen(Input)
  RenderCurrentScreen
  FrameLimiterEnd(...)
```

Notes:
- Screen switching happens inside `AppMain` based on edge-triggered key input.
- Backends are initialized once when the global render mode is set; screen transitions do not change video modes.
- `src/app/appperf.pas` provides an optional profiler HUD (toggle with F9) and sound-update timing hooks via `SetBasic2DOverlay` and `SetSoundUpdateHooks`.

## Known limitations

- VGA palette control is fixed to the shared VGA-256 palette (not yet configurable).
- DOSBox 0.74 is unstable with protected-mode VBE probing; prefer DOSBox-X/Recalbox or force VGA.
- EGA backend is implemented (Mode 0Dh, 16-color).
- DOS build copies use 8.3 filenames; keep unit filenames short (e.g., `rendcfg.pas`).

## Planned architecture

Mid-term:
- Tilemaps.
- UI widgets.
- Solid 3D lighting extensions (point/spot lights).
- Additional shading modes (Gouraud/Phong).
- Texture-mapped 3D.
- Rasterization performance pass (fill + Z-buffer).
- Lighting/collision performance pass.

Long-term:
- Swept mesh collision path (beyond AABB).
- Optional ASM fast paths for collision overlap and 3D raster setup.
- Higher-level game framework layer.
- Resource management.

## Extension guidelines

- New screens should be backend-agnostic and declare `RenderMode` only.
- New renderers should operate on surfaces; backends should be the only code touching hardware or OS-specific APIs.
- If you add a new backend or render mode, update `README.md` and this file.
