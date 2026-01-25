# Tutorial: Build and Run

## Goal

Build Retrograde on Linux (SDL) and DOS (GO32V2) using the provided scripts.

## Linux (SDL)

- Make sure SDL2 and the SDL2 Pascal units are installed.
- `compile.sh` uses `SDL_PAS_DIR` if set; otherwise it tries `$HOME/fp-units/sdl2/units`.

```sh
./compile.sh
```

Outputs:

- `built/svga2d`, `built/wire3d`, `built/vga2d`, `built/cga2d`, `built/ega2d`
- `built/assets/` copied from `assets/`

## DOS (GO32V2)

Run the batch file in a DOS environment (DOSBox/Recalbox):

```bat
compile.bat
```

Outputs:

- `built\svga2d.exe`, `built\wire3d.exe`, `built\vga2d.exe`, `built\cga2d.exe`, `built\ega2d.exe`

## Notes

- Linux builds enable SDL via `-dUSE_SDL` in `compile.sh`.
- DOS builds use `compile.bat`, which copies sources into `buildsrc` and builds from there.
