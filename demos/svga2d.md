# SVGA 2D Demo (`svga2d`)

## Purpose

Runs the SVGA Basic2D demo at 640x480, including joystick calibration and screen switching.

## App core + binary

- App core: `src/app/svgaapp.pas` (`AppSVGA`)
- Binary entry: `src/app/bin/svga2d.pas`

The binary sets `SetBasic2DSize(640, 480)` and `SetBasic2DVideoMode(vmSVGA)`, then runs `EngineRun(@AppSVGA)`.

## Run (Linux)

```sh
./compile.sh
./built/svga2d
```

## Run (DOS)

```bat
compile.bat
built\svga2d.exe
```
