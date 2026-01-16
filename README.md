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

## Engine Architecture Overview

The project is organized into **engine code** and **application code**, with a clear separation between reusable systems and game-specific logic.

```
src/
├── engine/
│   ├── bin/        # engine test binaries / tools
│   ├── core/       # engine bootstrap and lifecycle
│   ├── input/      # unified input system
│   └── platform/   # OS / environment abstraction
│
├── app/            # game- or tool-specific screens
│   ├── screen.pas
│   ├── screenmgr.pas
│   └── scrcalib.pas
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

* `inplinux.pas`

  * `/dev/input/js*` backend
  * event-driven joystick handling

* `inpdos.pas`

  * DOS gameport joystick polling

* `inpkey.pas` / `inpkeyli.pas`

  * non-blocking keyboard input
  * per-frame key state tracking

**Important constraint:**
Linux joystick input is **event-based**, not continuous. Axis values only update when movement crosses driver thresholds. Retrograde preserves last-known values rather than fabricating updates.

---

## Screen System (`src/app`)

### `screen.pas`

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

* demonstrates axis discovery
* handles Linux/DOS input differences correctly
* shows how to build interactive UI without blocking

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
* Cross-platform input abstraction
* Linux joystick support via `/dev/input/js*`
* DOS joystick support via gameport emulation
* Keyboard input with non-blocking polling
* Axis calibration tooling

---

## Planned Features

* Axis normalization and deadzones
* Input remapping
* Persistent configuration files
* Bitmap font rendering
* Low-level 2D raster graphics
* Isometric tile rendering
* Survival / simulation gameplay framework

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
