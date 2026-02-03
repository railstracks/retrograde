# Demos

This document lists the runnable demo binaries and the shared screens they use.

## Demo binaries

- `cga2d` — CGA Basic2D demo (Mode 04h). Core: `src/app/cgaapp.pas`. Binary: `src/app/bin/cga2d.pas`. See `demos/cga2d.md`.
- `ega2d` — EGA Basic2D demo (Mode 0Dh). Core: `src/app/egaapp.pas`. Binary: `src/app/bin/ega2d.pas`. See `demos/ega2d.md`.
- `vga2d` — VGA Basic2D demo (Mode 13h). Core: `src/app/vgaapp.pas`. Binary: `src/app/bin/vga2d.pas`. See `demos/vga2d.md`.
- `svga2d` — SVGA Basic2D demo + calibration/screen switching. Core: `src/app/svgaapp.pas`. Binary: `src/app/bin/svga2d.pas`. See `demos/svga2d.md`.
- `wire3d` — Software 3D wireframe demo. Core: `src/app/wireapp.pas`. Binary: `src/app/bin/wire3d.pas`. See `demos/wire3d.md`.
- `solid3d` — Software 3D solid fill demo. Core: `src/app/solidapp.pas`. Binary: `src/app/bin/solid3d.pas`. See `demos/solid3d.md`.
- `tex3d` — Software 3D textured demo. Core: `src/app/texapp.pas`. Binary: `src/app/bin/tex3d.pas`. See `demos/tex3d.md`.
- `pcsdemo` — PC speaker + MIDI + text pipeline demo. Core: `src/app/pcsapp.pas`. Binary: `src/app/bin/pcsdemo.pas`. See `demos/pcsdemo.md`.

## Shared screens

Screens are reusable and documented separately:

- `scrcalib` — joystick calibration screen. See `demos/scrcalib.md`.
- `scrdem2d` — 2D demo screen (sprites, tiles, bounce). See `demos/scrdem2d.md`.
- `scrwire` — wireframe 3D screen. See `demos/scrwire.md`.
- `scrsolid` — solid 3D screen. See `demos/scrsolid.md`.
- `scrtex` — textured 3D screen. See `demos/scrtex.md`.
- `scrpcs` — PC speaker + MIDI text demo screen. See `demos/scrpcs.md`.
