# Retrograde Engine

**Retrograde** is a small, deliberately low-level, retro-inspired game engine written in **FreePascal**, designed to target both **native Linux** and **DOS (via DOSBox / Recalbox)** from a single codebase.

The project exists to explore *retro-era constraints with modern discipline*: simple graphics, explicit control flow, deterministic behavior, and minimal dependencies — while still taking advantage of modern tooling, simulation capacity, and structured engine design.

Retrograde is not a general-purpose engine. It is a **homebrew-focused framework** intended for:

* small to medium-scale games
* experimental mechanics
* long-lived personal projects
* environments where SDL, OpenGL, or heavyweight middleware are undesirable

---

## Design Philosophy

### 1. Retro-first, not retro-limited

Retrograde embraces the *feel* and *constraints* of late-80s / early-90s games:

* flat colors, primitive shapes
* minimal animation
* explicit UI layouts
* deterministic logic

…but it is not bound to original hardware limits. Simulation, world state, and logic are allowed to scale well beyond what period machines could handle.

### 2. Explicit over implicit

Everything in Retrograde is designed to be:

* readable
* traceable
* debuggable

There is no hidden threading, no background polling, no magic callbacks. Game flow is explicit and predictable.

### 3. Platform differences are real — and respected

DOS and Linux behave *fundamentally differently*.

Retrograde does **not** attempt to erase these differences. Instead:

* each platform has its own backend
* the engine provides a unified *semantic* interface
* platform-specific behavior is handled once, centrally

### 4. Screens, not states

The engine is built around **screens**:

* menus
* calibration tools
* gameplay
* debugging views

Each screen:

* owns its own logic and rendering
* never polls hardware directly
* receives input as immutable state snapshots

This keeps UI, gameplay, and tools structurally consistent.

---

## Target Environments

### Primary

* **Linux (x86_64)** — native binaries
* **DOS (GO32V2)** — via DOSBox, Recalbox, or similar environments

### Input Devices

* Keyboard
* Gamepads (Xbox-style controllers tested)
* DOS gameport emulation via DOSBox

### Display

* Text-mode and low-level graphics initially
* Designed to support VGA-style raster graphics later

---

## Documentation

* `tutorials.md` — index of engine tutorials and examples
* `tutorials/` — tutorial content files
* `demos.md` — index of runnable demos and screens
* `demos/` — demo and screen documentation
* `reference.md` — index of engine reference categories
* `reference/` — technical reference manual by category

---

## Engine Architecture Overview

The project is organized into **engine code** and **application code**, with a clear separation between reusable systems and game-specific logic.

```
src/
├── app/
│   ├── bin/        # app entry points / binaries
│   ├── svgaapp.pas
│   ├── vgaapp.pas
│   ├── wireapp.pas
│   ├── cgaapp.pas
│   ├── egaapp.pas
│   ├── pcsapp.pas
│   ├── screens/
│   │   ├── scrcalib.pas
│   │   ├── scrdem2d.pas
│   │   └── scrwire.pas
│   └── actors/     # actor definitions (future)
│
├── engine/
│   ├── core/       # engine bootstrap, screen base, screen manager
│   ├── input/      # unified input system
│   ├── platform/   # OS / environment abstraction
│   └── render/     # surfaces, renderers, backends
```

### Core Engine (`src/engine/core`)

* `engine.pas`

  * engine bootstrap
  * main loop orchestration
  * lifecycle management

### Platform Layer (`src/engine/platform`)

* abstracts OS-specific behavior
* identifies runtime platform (Linux vs DOS)
* provides safe initialization / shutdown hooks

### Input System (`src/engine/input`)

The input system is one of Retrograde’s most important components.

Key concepts:

* **Persistent engine-owned input state**
* **Event-driven backends (Linux)** unified with **polled backends (DOS)**
* **Screens never poll hardware**

Important files:

* `inpstate.pas`

  * defines `TInpState`
  * axis and button storage
  * engine-level button constants (`BTN_UP`, `BTN_ENTER`, etc.)

* `enginp.pas`

* owns the persistent input state
* polls platform backends
* snapshots state for screens
* maps keyboard input into engine buttons (alphanumerics, punctuation, modifiers, F-keys)

* `inplinux.pas`

  * `/dev/input/js*` backend
  * event-driven joystick handling

* `inpdos.pas`

  * DOS gameport joystick polling

* `inpkey.pas` / `inpkeyli.pas` / `inpkeysdl.pas`

  * non-blocking keyboard input
  * per-frame key state tracking
  * SDL event-driven keyboard input when `USE_SDL` is enabled

**Important constraint:**
Linux joystick input is **event-based**, not continuous. Axis values only update when movement crosses driver thresholds. Retrograde preserves last-known values rather than fabricating updates.

---

## Rendering Architecture

Rendering is split into four layers to keep screens backend-agnostic and allow multiple pipelines:

```
Screen
  -> Renderer (Text or Basic2D)
  -> Surface (TextSurface or Surf2D)
  -> Backend (Text, VGA/SVGA, SDL)
  -> Hardware / OS
```

### Render modes

Defined in `src/engine/render/render.pas`:

```
TRenderMode = (
  rmText,     // character-based rendering
  rmBasic2D   // pixel-based 2D rendering
);
```

The application sets a single **global render mode** (text or Basic2D) via `SetRenderMode` before screens are created. The screen manager renders through that mode for the entire run and does not switch video backends during screen changes. The Basic2D surface size is configured up front via `SetBasic2DSize` in `RendCfg` (default 320x200; the demo app sets 640x480).

On DOS backends, `SetBasic2DVSyncEnabled` controls whether `Present` waits for vertical retrace (default on).

### Text pipeline (complete)

* Surface: `TTextSurface` (grid of characters + colors)
* Renderer: `ITextRender` / `TTextRenderer`
* Backend: `TTextBackend`
  * DOS: CRT
  * Linux: ANSI escape sequences

### Basic2D pipeline (DOS + Linux)

* Surface: `TSurf2D` (linear 8-bit framebuffer)
* Renderer: `IBasic2DRender` / `TBasic2DRenderer`
* Backend: `TVGABackend` (Mode 13h)
* Backend: `TSVGABackend` (VBE 640x480 preferred, 640x400 fallback, 2x upscale from 320x200 with letterbox as needed)
* Backend: `TCGABackend` (Mode 04h, 320x200x2, 4-color palette)
* Backend: `TEGABackend` (Mode 0Dh, 320x200x4, 16-color palette)
* Backend: `TSDLBackend` (SDL2 window + texture, palette-expanded from 8-bit surface)
* Textures/Sprites: `TTexture2D` + `TSprite2D`, loaded via `pcx.pas` and drawn with renderer blit/tile helpers

Important DOS detail: GO32V2 protected mode cannot address VGA memory with a normal pointer. The VGA backend uses an absolute segment mapping at `$A000:0000` to write the framebuffer.

### Backend ownership rule

Only the selected backend may own the video mode. Backends are initialized once (when the app sets the global render mode) and shut down only at engine shutdown. Screen transitions do not change video modes, which avoids mode conflicts, flicker, and black screens.

### Backend selection

* DOS: `Basic2D` uses SVGA if available, otherwise VGA.
* DOS: `vmCGA` forces CGA (Mode 04h, 4-color).
* DOS: `vmEGA` forces EGA (Mode 0Dh, 16-color).
* Linux: `Basic2D` uses SDL.
* If SVGA is available but fails to initialize, the engine falls back to VGA.

Linux builds expect SDL2; `compile.sh` defines `USE_SDL` and links `-lSDL2`. If FPC cannot find the `sdl2` unit, set `SDL_PAS_DIR` to the directory containing `sdl2.pas` and its `.inc` files (for example `~/fp-units/sdl2/units`).

---

## Engine State Registry

The engine provides a small hash-based state registry for runtime values shared across screens and systems.

* Unit: `src/engine/core/engstate.pas`
* Example keys:
  * `VIDEOMODE` (e.g. `320x200x8`)
  * `VIDEOMODE_W`, `VIDEOMODE_H`, `VIDEOMODE_BPP`
  * `SVGA_AVAILABLE` (1/0)
  * `SVGA_ACTIVE` (1/0)
  * `VBE_OK` (1/0), `VBE_VERSION` (e.g. `2.0`)
  * `VBE_MODE_0100`, `VBE_MODE_0101` (1/0)

---

## Screen System (`src/app`)

### `screen.pas` (engine core)

Defines the base `TScreen` class:

* `Enter`
* `Update`
* `Render`
* `Leave`

Screens:

* are pure logic + rendering
* receive `TInpState`
* never block or poll devices

### `screenmgr.pas`

* owns the active screen
* routes update/render calls
* manages transitions

### Calibration Screen (`scrcalib.pas`)

The joystick calibration screen is both a tool and a reference implementation:

* runs in Basic2D mode
* draws slider bars with focal points for axis values
* handles Linux/DOS input differences correctly

### 2D Demo Screen (`scrdem2d.pas`)

* Render mode: `rmBasic2D`
* Demonstrates pixels, lines, rects, fill rects, tiling, and sprite blits

### Screen switching (`svgaapp.pas`)

* Left/Right arrows cycle between screens
* Screens are created by ID
* App sets `rmBasic2D` as the global render mode at startup
* Demonstrates screen switching within a single render pipeline

---

## Programming Guidelines (Important)

### 1. Never poll input inside screens

All hardware input must go through the engine input layer. Screens only *consume* `TInpState`.

### 2. Never block inside `Update`

Blocking calls (e.g. `ReadKey`) will stall the entire engine loop, especially on Linux.

### 3. Initialize state explicitly

FreePascal does **not** auto-initialize records. Always call `ClearInpState` or equivalent.

### 4. Beware of variable shadowing

Pascal allows local variables to shadow globals. This can silently break engine state.

### 5. Respect platform semantics

* DOS input is polled and continuous
* Linux input is event-driven and sparse

The engine architecture accounts for this; game logic should not attempt to “fix” it.

---

## Current Features

* Engine bootstrap and lifecycle
* Screen-based UI system
* Global render mode selection at app start
* Runtime screen switching
* Cross-platform input abstraction
* Linux joystick support via `/dev/input/js*`
* DOS joystick support via gameport emulation
* Keyboard input with non-blocking polling
* Axis calibration tooling (Basic2D slider UI)
* Text rendering pipeline (DOS + Linux)
* Basic2D rendering pipeline (DOS VGA/SVGA + Linux SDL)
* VGA Basic2D backend (Mode 13h, 256-color) with `vga2d` test app
* SVGA Basic2D demo (`svga2d`) with calibration + screen switching
* CGA Basic2D backend (Mode 04h, 4-color) with `cga2d` test app
* EGA Basic2D backend (Mode 0Dh, 16-color) with `ega2d` test app
* Configurable Basic2D surface size (`SetBasic2DSize` in `RendCfg`)
* Configurable DOS Basic2D video mode (`SetBasic2DVideoMode` in `RendCfg`)
* 2D demo screen
* PCX texture loading (8-bit, palette-mapped to VGA 256)
* Sprite blitting with optional transparent keying
* Sprite animations with named states and frame timing
* Tileable background rendering (Basic2D)
* WAV sound playback (SDL audio + DOS Sound Blaster)
* MIDI playback on DOS via MPU-401 UART (Linux stub)
* Sound mode selection (`SoundSetMode`) for SB16, SB8, or PC speaker output (auto-init DMA with IRQ stall watchdog on DOS); default is `smNone` unless set
* Software wireframe 3D pipeline (triangle mesh + edge adjacency culling)
* Wireframe demo app (`wire3d`) with camera orbit and line batching
* DOS-optimized line rasterizer with octant batching (wireframe)
* Solid 3D demo app (`solid3d`) with flat-colored triangle fill
* Textured 3D demo app (`tex3d`) with PCX texture sampling
* Solid 3D lighting (ambient + directional Lambert shading with palette ramp; per-mesh radiance)
* Solid 3D point lights (Lambert + distance falloff)
* Solid 3D spot lights (cone attenuation)
* Solid 3D shader modes (unlit/Lambert/Gouraud/Phong)
* Texture-mapped 3D pipeline (textured batch + textured rasterizer)
* Stamped Z-buffer clear (lazy clear per frame) for solid/textured pipelines
* ASM span loops for Z+fill/blit/shade ramp on DOS (GO32V2)
* Swept AABB collision checks via `TS3DWorld.MoveTo`
* Actor movement helpers (`S3DAct`) with local-axis movement and collision reporting
* Simple sphere primitive for collision testing (`S3DMeshInitSphere`)
* Optional profiler HUD (build/raster/present/Z-clear timing)

### Known limitation

* DOSBox 0.74 is unstable with protected-mode VBE probing; prefer DOSBox-X/Recalbox for SVGA or force VGA.
* DOS build uses 8.3 filenames when copying sources; keep unit filenames short (e.g., `RendCfg`).
* DOS audio uses Sound Blaster at 22.05 kHz and requires a valid `BLASTER` env (or defaults to `A220 I7 D1`). SB16 16-bit mode uses `H` DMA (default `5`); PC speaker mode uses PIT channel 2 and `.pcs` tone lists.
* MIDI playback is currently DOS-only (MPU-401 UART); Linux builds stub out MIDI.
* EGA Basic2D mode is implemented (Mode 0Dh, 16-color). CGA is implemented (Mode 04h, 4-color).

---

## Planned Features

* Axis normalization and deadzones
* Input remapping
* Persistent configuration files
* Bitmap font rendering
* Low-level 2D raster graphics
* Isometric tile rendering
* Survival / simulation gameplay framework
* VGA palette control
* Tilemaps
* UI widgets
* Software 3D / wireframe mode (full pipeline)
* Texture animation + UV transforms
* Swept mesh collision path (beyond AABB)
* Optional ASM fast-paths for collision overlap and 3D raster setup
* Further rasterization performance pass (fill + Z-buffer)
* Further lighting/collision performance pass
* Game framework layer
* Resource management

---

## Intended Use

Retrograde is designed for:

* personal projects
* experimental games
* homebrew console builds
* learning and documentation

It is **not** intended to compete with modern engines or provide a batteries-included experience.

If you enjoy knowing exactly what your code is doing, Retrograde is for you.

---

## License

TBD — currently private / experimental.

---

**Retrograde** — *forward-looking by going backwards.*
