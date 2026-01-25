# EGA 2D Demo (`ega2d`)

## Purpose

Runs the Basic2D demo screen in EGA Mode 0Dh (320x200, 16 colors).

## App core + binary

- App core: `src/app/egaapp.pas` (`AppEGA`)
- Binary entry: `src/app/bin/ega2d.pas`

The binary sets `SetBasic2DSize(320, 200)` and `SetBasic2DVideoMode(vmEGA)`, then runs `EngineRun(@AppEGA)`.

## Run (Linux)

```sh
./compile.sh
./built/ega2d
```

## Run (DOS)

```bat
compile.bat
built\ega2d.exe
```
