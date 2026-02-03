# Solid 3D Demo (`solid3d`)

## Purpose

Runs the software solid 3D demo with flat-colored triangle fill and flat (Lambert) lighting.

## App core + binary

- App core: `src/app/solidapp.pas` (`AppSolid`)
- Binary entry: `src/app/bin/solid3d.pas`

The binary sets the Basic2D surface size and runs `EngineRun(@AppSolid)`.

## Run (Linux)

```sh
./compile.sh
./built/solid3d
```

## Run (DOS)

```bat
compile.bat
built\solid3d.exe
```
