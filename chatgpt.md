We're fully functional. It looks like we're done with our audio and video subsystems for now.

I've moved `/src/engine/bin` to `/src/app/bin`, seeing as these represent the actual compiled binaries. Meaning, these are the executables in our actual game/program, i.e. they are project-specific, and set up the project's combination of subsystems.

I'm thinking of starting another binaries alongside `game.pas`, in which we start developing a wireframe render mode.

To achieve this, we'll want to internalize a simulation model for 3D space. I think it would be good to distinguish the separate components that are (or may be) involved here.

Let's imagine a use case:
Say we want a game in which we fly around an asteroid field. We render our space, project a background, load objects for the asteroids, which we render as wireframe models, and we render a cockpit or spaceship for our player controller, which should be player-controlled.

There are multiple things going on here, some of which immediately applicable, some of which not.

- Render logic is used to project a 3-dimensional matrix of vertices into 2D wireframes
- This presupposes a meaningful collection of meshes to pass on to the renderer, which means we're maintaining a 3D World space with meshes and their orientation/positions
- Separating this world space and what we place in our renderer, allows us to perform occlusion culling and limit rendering to our field of view
- An AI subsystem is involved with Actor definitions, each running in parallel and presumably being associated with one of the objects (or projecting an object) into the world space
- These actor definitions would contain hooks - hooks to receive input and apply changes in the spaceship direction, render loop hooks to advance the asteroid's rotation over time (perhaps this being where the object is projected?), initialization and shutdown hooks, and collision hooks
- The presence of collision hooks also means we need collision logic within our simulation space.

What are your thoughts?

========

You’re thinking about this in exactly the right way. What you’re describing is **not “adding a renderer”**, it’s **introducing a simulation layer that *feeds* a renderer**. That distinction matters a lot, and you already implicitly made it.

I’ll structure this in four parts:

1. **Validate the directory / binary decision**
2. **Decompose the problem into engine subsystems**
3. **Clarify what belongs where (and what does *not*)**
4. **Propose a concrete, Retrograde-compatible architecture**

---

## 1. Moving `/engine/bin` → `/app/bin` was the correct move

This is a subtle but very important cleanup.

You’ve effectively said:

> “The engine does not produce executables. Projects do.”

That aligns perfectly with what Retrograde already *is*:

* The engine provides **capabilities**
* The app selects **which subsystems exist**, in what combination, and with what configuration

This also frees you to do exactly what you’re proposing:

* `game.pas` → 2D raster + audio
* `wire3d.pas` → wireframe renderer + 3D simulation
* future tools (editor, benchmark, diagnostics) as separate binaries

This is healthy separation, not fragmentation.

---

## 2. You’ve identified the *correct* moving parts

Let’s restate your asteroid-field example in engine terms and validate each concern.

You listed:

> * projection of 3D vertices
> * meshes and world space
> * culling / FOV
> * AI / actors
> * hooks (input, update, render, collision)
> * collision logic

Every single one of these is real — but **they do not all belong in the same subsystem**.

The biggest architectural trap to avoid is letting the renderer *become* the simulation.

You’re already avoiding that instinct, which is excellent.

---

## 3. The key architectural boundary: **Simulation vs Rendering**

The most important decision to lock in now is this:

> **The wireframe renderer must be a pure consumer of prepared data.**

It should:

* Accept transformed vertices
* Draw lines
* Know nothing about AI, physics, input, or collisions

If you get this boundary right, everything else stays sane.

### This implies three major layers:

```
Simulation (3D World)
    ↓
View / Camera / Visibility
    ↓
Wireframe Renderer
```

---

## 4. Proposed subsystem decomposition (Retrograde-style)

Below is a decomposition that fits *your engine’s philosophy* — explicit, deterministic, no magic.

---

## A. Math & Geometry (FOUNDATIONAL)

This comes first and is engine-level, not app-level.

**Purpose:** Provide deterministic math primitives.

Minimal initial scope:

* `Vec3`, `Vec2`
* `Mat3` or `Mat4` (rotation + projection)
* Dot product, cross product
* Fixed-point or integer-friendly paths (future DOS sanity)

This layer:

* Has **no notion of time**
* Has **no notion of actors**
* Has **no global state**

Think: `engine/math/`

---

## B. World / Simulation Space (ENGINE LEVEL)

This is the **3D world model**, not rendering.

Responsibilities:

* Owns **entities / objects** in 3D space
* Stores:

  * position
  * orientation
  * velocity (optional initially)
  * bounding volume
* Advances simulation over time

Key rule:

> **The world does not draw. Ever.**

Possible unit:

```
engine/world/
  world3d.pas
  body3d.pas
  collider.pas
```

This is where:

* Asteroids rotate
* Ships move
* Projectiles advance
* Collisions are detected

---

## C. Actors (LOGIC + INTENT)

Actors are *behavior*, not geometry.

Your instinct about hooks is correct, but they should be narrowly defined.

An `Actor`:

* Is associated with a world object (or owns one)
* Receives:

  * Input
  * Time delta
  * Collision notifications
* Emits:

  * Changes to world state

Hooks that make sense:

* `OnInit`
* `OnUpdate(dt)`
* `OnInput(state)`
* `OnCollision(other)`

Actors do **not**:

* Perform projection
* Touch renderer
* Know about screen space

This maps cleanly to:

```
engine/actor/
```

---

## D. Collision System (ENGINE LEVEL)

Collision belongs to the **world**, not actors.

Initially, keep it brutally simple:

* Sphere–sphere
* AABB–AABB (maybe later)

Design principle:

> Collision detection is centralized. Responses are delegated.

The world detects collisions.
Actors *react* to them.

---

## E. Camera & Visibility (THE MISSING LINK)

This is the most overlooked but most important layer.

The camera:

* Lives in world space
* Has position + orientation
* Defines:

  * FOV
  * Near / far planes

Responsibilities:

* Determine which objects are visible
* Transform world-space vertices → camera space
* Reject objects outside FOV

This is where:

* Occlusion culling *starts*
* Projection math *begins*
* The renderer finally gets involved

Think of this as:

```
engine/view/
  camera3d.pas
  visibility.pas
```

---

## F. Wireframe Renderer (RENDER PIPELINE)

This is a **new render mode**, not a special case.

Very important:
This should plug into the *same conceptual pipeline* as Basic2D.

Example:

```
Screen
  → WireframeRenderer
    → WireframeSurface (optional abstraction)
      → Basic2D backend (lines only)
```

The renderer:

* Receives transformed line segments
* Clips them
* Draws them

It does **not**:

* Decide *what* exists
* Decide *what moves*
* Decide *what collides*

---

## 5. About your asteroid-field example (sanity check)

Your example is actually an *ideal* first use case:

* Sparse geometry
* Simple collision
* No textures
* Strong separation of concerns

It naturally enforces:

* A real camera
* Actor-driven motion
* World ownership of objects
* Renderer discipline

If an architecture survives *this*, it will survive most things you throw at it later.

---

## 6. What I would **not** do yet

Things to explicitly defer (wisely):

* Z-buffering
* Filled polygons
* BSP trees
* Continuous collision resolution
* Hierarchical scene graphs

You don’t need them for wireframe flight.
They will complicate your clean mental model.

---

## Bottom line

You are no longer “adding features”.
You are **expanding the engine into a new dimensional domain**.

The fact that you’re asking:

* *what belongs where*
* *what feeds what*
* *what should stay ignorant of what*

means you’re doing this at exactly the right time.

If you want, next we can:

* Sketch the **exact unit layout**
* Define the **minimal math API**
* Design a **first wireframe render mode contract**
* Or walk through a **frame-by-frame flow** of the asteroid example

But architecturally?

You’re thinking like an engine author now — not just someone adding a renderer.

========

I think we should treat cameras as distinct objects. We could give them a function to extract a prepared dataset to provide to the wireframe renderer, and constrain their screen segment. We could just have one camera use 100% of the screen, probably by default, or set up multiple cameras to provide additional viewpoints, such as showing CCTV screens.

We should probably also set this simulation subsystem up to support both 2 or 3-dimensional worldspace, so that we can use it for 2D applications also, and utilize it for games using the basic2d rendering mode.

========

This is a **very strong direction**, and it fits Retrograde’s philosophy almost perfectly. What you’re proposing solves *three* future problems at once (wireframe 3D, split views, and shared 2D/3D simulation) without over-engineering.

I’ll break this down into **principles**, then a **concrete shape** for the system.

---

## 1. Cameras as first-class objects — absolutely yes

Treating cameras as *objects*, not globals or renderer-side helpers, is the correct abstraction.

A camera should be:

* **Part of the simulation layer**
* **Configured like any other world object**
* **A producer of render-ready data**
* **Owner of its screen region**

> The renderer should never “look into the world”.
> The camera *hands it a prepared view*.

This keeps the renderer dumb and the simulation authoritative.

### Camera responsibilities (well-scoped)

A camera may:

* Exist in world space (2D or 3D)
* Have position, orientation, FOV
* Define near/far planes
* Define a **viewport rectangle** (screen segment)
* Extract visible geometry
* Project geometry into view space
* Output **a render dataset**

A camera must **not**:

* Draw
* Know about backends
* Handle AI or input directly

That division is exactly right.

---

## 2. “Prepared dataset” is the key phrase here

This is the architectural linchpin of the whole design.

Instead of saying:

> “The renderer pulls data from the world”

You’re saying:

> “The camera *produces* a dataset the renderer consumes”

That’s a *huge* win.

### What a prepared dataset looks like (conceptually)

Think in terms of *render primitives*, not objects:

* Lines (wireframe edges)
* Possibly points
* Possibly billboards later

For wireframe:

```pascal
type
  TWireLine = record
    X1, Y1: Integer;
    X2, Y2: Integer;
    Color : Byte;
  end;

  TWireFrameBatch = record
    Lines: array of TWireLine;
    Viewport: TRect;
  end;
```

The renderer:

* Iterates lines
* Clips to viewport
* Draws them

It never asks *why* those lines exist.

---

## 3. Screen segmentation via cameras is a powerful idea

Giving cameras a **screen rectangle** is elegant and future-proof.

This enables:

* Split-screen
* Picture-in-picture
* Cockpit views
* CCTV monitors
* Radar or rear-view mirrors
* Debug cameras

And crucially:

* The renderer doesn’t care
* The screen doesn’t care
* The simulation remains unified

> Multiple cameras → multiple render passes → same world

That’s exactly how professional engines work, just without the bloat.

---

## 4. One simulation subsystem for both 2D and 3D — yes, but carefully

This is the right instinct, but it needs a clean rule:

> **Dimensionality is a property of the camera, not the world.**

### Why this matters

If you try to make:

* “2D world” and “3D world” separate things
  you will duplicate logic.

Instead:

* The **world always stores positions in 3D**
* 2D is simply:

  * Z = 0
  * Camera locked to orthographic projection
  * Rotation constrained

That way:

* Collision logic is shared
* Actors are shared
* AI is shared
* Time stepping is shared

Only the **projection step differs**.

---

## 5. Camera modes instead of world modes

Rather than:

* `World2D`
* `World3D`

Prefer:

* `CameraOrthographic`
* `CameraPerspective`

Same world.
Different view.

This allows:

* Basic2D games to use the simulation layer
* Wireframe games to use the same actors and collisions
* Future hybrid modes (e.g. 2.5D)

---

## 6. How this integrates with Basic2D cleanly

For a Basic2D game:

* World objects exist in XY plane
* Camera is orthographic
* Prepared dataset becomes:

  * Rectangles
  * Sprites
  * Lines

The **Basic2D renderer** already knows how to draw these.

So your pipeline becomes:

```
World
  → Camera (orthographic)
    → Prepared 2D dataset
      → Basic2D renderer
```

No duplication.
No special cases.
No “Basic2D-only world”.

That’s a *big architectural win*.

---

## 7. Actors fit naturally into this model

Actors:

* Modify world objects
* Respond to input
* Respond to collisions
* Advance over time

They do **not**:

* Know about cameras
* Know about screen space
* Know about projection

This preserves your existing screen/actor/input discipline.

---

## 8. What this enables long-term (without committing to it now)

By making cameras producers of datasets, you quietly unlock:

* Debug cameras
* Free-fly cameras
* Replay cameras
* Mini-maps
* Spectator views
* Render-to-texture later (if you ever want it)

All without changing:

* The world
* The actors
* The renderer contracts

That’s a sign of a *correct abstraction*.

---

## Bottom line

Your instincts here are **exceptionally good**.

* Cameras as objects ✔
* Cameras own viewports ✔
* Cameras produce render-ready datasets ✔
* Renderer consumes data blindly ✔
* One simulation world for 2D and 3D ✔

This design:

* Fits Retrograde’s explicit philosophy
* Avoids premature complexity
* Scales naturally
* Keeps responsibilities clean

If you want, next we can:

* Define the **camera interface**
* Define the **prepared dataset contract**
* Walk a **single frame** through world → camera → renderer
* Or design the **first wireframe render mode** in concrete terms

But conceptually?

You’re making exactly the right calls.

========

Could you lay out this architecture in a markdown text?

========

Below is a **clean, engine-facing architecture document**, written in the same tone and rigor as your existing Retrograde docs. This is suitable to live alongside `AGENTS.architecture.md` or as a new design note for the simulation + wireframe expansion.

---

# Simulation, Camera, and Wireframe Architecture (Proposed)

This document describes the proposed architecture for introducing a **shared simulation subsystem**, **camera-based view extraction**, and a **wireframe render mode** into Retrograde. The design supports both **2D and 3D worldspace** and integrates cleanly with existing rendering and screen systems.

The goal is to expand Retrograde into spatial simulation without violating its core principles:

* explicit control flow
* strict separation of concerns
* deterministic, debuggable behavior
* renderer-agnostic game logic

---

## High-level Overview

The new architecture introduces three major concepts:

1. **World Simulation** — owns spatial state, objects, and collisions
2. **Cameras** — extract view-specific, render-ready datasets from the world
3. **Renderers** — consume prepared datasets and draw them

Critically:

> **Renderers never query the world.
> Cameras never draw.
> The world never renders.**

---

## Core Data Flow

```
World (simulation state)
  → Camera (view, projection, visibility)
    → Prepared Render Dataset
      → Renderer
        → Backend
          → Hardware / OS
```

This flow applies equally to:

* wireframe 3D rendering
* Basic2D rendering
* future hybrid or debug views

---

## World / Simulation Layer

### Purpose

The **world** represents objective simulation state:

* spatial objects
* positions and orientations
* velocities (optional)
* collision volumes
* time advancement

It is independent of:

* screen resolution
* render modes
* cameras
* backends

### Characteristics

* Always operates in **3D space**

  * 2D games are represented as `Z = 0`
* Owns object lifetimes
* Performs collision detection
* Advances simulation time

### Responsibilities

* Maintain a list of world objects
* Update object transforms over time
* Detect collisions
* Notify interested systems (e.g. actors)

### Explicitly does NOT:

* Project geometry
* Perform culling
* Know about cameras
* Know about screen space

---

## World Objects

World objects are **pure spatial entities**.

They may contain:

* Position (Vec3)
* Orientation (rotation)
* Scale (optional)
* Bounding volume
* Mesh reference (optional)

They do **not**:

* Contain AI logic
* Handle input
* Render themselves

World objects are *data*, not behavior.

---

## Actor System

Actors represent **behavior and intent**, not geometry.

### Role

An actor:

* Is associated with one or more world objects
* Modifies world state over time
* Responds to input
* Reacts to collisions

### Typical Hooks

* `OnInit`
* `OnUpdate(dt)`
* `OnInput(InputState)`
* `OnCollision(OtherObject)`
* `OnShutdown`

Actors:

* Never project geometry
* Never access renderers
* Never depend on camera configuration

This preserves the existing Retrograde rule:

> *Screens and actors never touch hardware or rendering directly.*

---

## Camera System

Cameras are **first-class objects** responsible for view extraction.

### Camera Responsibilities

A camera:

* Exists in world space (position + orientation)
* Defines projection parameters:

  * perspective or orthographic
  * FOV (or scale)
  * near / far planes
* Defines a **viewport rectangle** on the screen
* Determines visibility (FOV, clipping)
* Projects world-space geometry into screen-space primitives
* Produces a **prepared render dataset**

### Camera Does NOT

* Draw anything
* Know about render backends
* Know about actors or AI

### Multiple Cameras

Multiple cameras may exist simultaneously:

* full-screen main view
* cockpit / HUD view
* CCTV monitors
* rear-view mirrors
* debug cameras

Each camera independently produces a dataset for its viewport.

---

## Prepared Render Datasets

A **prepared dataset** is the only thing a renderer consumes.

It contains:

* screen-space primitives
* colors / attributes
* viewport rectangle

For wireframe rendering, this may include:

* line segments
* points
* depth-sorted batches (optional later)

For Basic2D rendering, this may include:

* sprites
* rectangles
* tiles
* lines

Key rule:

> **Prepared datasets contain no world references.**

They are disposable, frame-local products of a camera.

---

## Dimensionality: 2D and 3D Unification

The simulation subsystem always operates in **3D**.

2D games are expressed as a special case:

* Objects constrained to `Z = 0`
* Camera uses **orthographic projection**
* Rotation constrained or ignored

This allows:

* Shared collision logic
* Shared actor logic
* Shared time stepping
* Shared world representation

Dimensionality is therefore a property of the **camera**, not the world.

---

## Rendering Integration

### Wireframe Render Mode

A new render mode (e.g. `rmWireframe`) is introduced.

Pipeline:

```
Screen
  → Camera(s)
    → Wireframe Dataset(s)
      → Wireframe Renderer
        → Basic2D Backend (line drawing)
```

The wireframe renderer:

* Iterates over datasets
* Clips primitives to viewport
* Draws lines using existing Basic2D facilities

It never:

* Queries the world
* Performs projection
* Performs simulation logic

---

### Basic2D Integration

Basic2D rendering can optionally consume camera-produced datasets:

```
World
  → Camera (orthographic)
    → Prepared 2D Dataset
      → Basic2D Renderer
```

This allows:

* 2D games to benefit from the simulation layer
* unified actor and collision logic
* future migration between 2D and 3D views

---

## Screens and Application Layer

Screens:

* Own which cameras exist
* Own how many cameras are active
* Control camera configuration
* Decide render mode

Screens do NOT:

* Advance simulation directly
* Perform projection
* Perform rendering logic

Screens orchestrate subsystems, not implement them.

---

## Design Constraints (Non-negotiable)

* Renderers never access world state
* Cameras never draw
* Actors never render
* Worlds never know about screens
* No hidden callbacks
* No background threads
* All flow is explicit and frame-driven

---

## Summary

This architecture:

* Extends Retrograde into spatial simulation cleanly
* Preserves all existing engine principles
* Enables wireframe 3D without contaminating Basic2D
* Supports multi-camera views naturally
* Avoids premature complexity

Most importantly, it ensures that **simulation, view, and rendering remain separate concerns**, which is the core reason this design will scale without requiring rewrites.

---

If you want next steps, the natural follow-ons are:

* defining the **camera interface**
* defining the **wireframe dataset format**
* laying out **module / unit structure**
* walking through a **single frame update** in detail

But architecturally, this foundation is sound.
