# VGA 2D Demo (`vga2d`)

## Purpose

Runs the Basic2D demo screen in VGA Mode 13h (320x200, 256 colors).

## App core + binary

- App core: `src/app/vgaapp.pas` (`AppVGA`)
- Binary entry: `src/app/bin/vga2d.pas`

The binary sets `SetBasic2DSize(320, 200)` and `SetBasic2DVideoMode(vmVGA)`, then runs `EngineRun(@AppVGA)`.

## Run (Linux)

```sh
./compile.sh
./built/vga2d
```

## Run (DOS)

```bat
compile.bat
built\vga2d.exe
```
