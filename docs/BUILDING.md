# Building it

## What you need

* Python 3. Nothing else needs installing, unless you want to redraw the dashboard
* [BeebAsm](https://github.com/stardot/beebasm). Put `beebasm.exe` in this folder, have it on your `PATH`, or use `--beebasm`
* [The original source](https://github.com/markmoxon/elite-source-code-commodore-64). Clone it in this folder or next to it, or
  use `--original`. It isn't changed

This was made for commit `99b5ec798741dfbb18df84e4a5877471ca25a0ec` of the original. If it has changed since then, the build
stops and says so. To go back to the right one, run `git checkout 99b5ec7` in the original's folder.

## Options

    python build.py                  build elite65.prg and elite65.d81
    python build.py --max            start with a maxed-out commander, which is handy for testing
    python build.py --art            redraw the dashboard first (needs numpy and Pillow)

`commanders.d81` is only made if there isn't one, so your saved games are safe.

## What it does

1. `tools/convert.py` reads the original and writes a converted copy to `build-output`. Read that if you want to see the whole
   program: the new code is at the end of `elite-source.asm`, from `M65ON` on
2. BeebAsm assembles the ship blueprints, and `tools/shade.py` works out their faces, normals and texture positions
3. BeebAsm assembles the game, the loader, and the code that makes the textures
4. `tools/pack.py` packs it all into one BASIC 65 program, which unpacks itself

It takes about ten seconds.

## Folders

| | |
|---|---|
| `mega65` | The new code. A line that says `@original 100-120` is filled in with those lines of the original's `elite-source.asm` |
| `tools` | The converter, the packer, and the scripts that make the artwork and textures |
| `build-output` | Everything that is made along the way |

## Changing how it looks

| To change | Edit |
|---|---|
| The Cobra's plating | `cobra` in `tools/texture.py` |
| The station's plating | `draw` in `tools/texture.py`. The corridor uses this too |
| The corridor's stripes and lights, and the billboard | `.bay` and `.bil1` in `mega65/elite-m65-texgen.asm` |
| The planet | The numbers after `grnd` in `mega65/planetgen.asm` are the seed for the landscape. `ghue` and `glight` are its colours |
| Laser colours, and the length of each sound | `lscl` and `lsln2` in `mega65/laser.asm` |
| The laser's pitch | `lsfq` in `mega65/lasli.asm` |
| Ship colours | `coltab` in `mega65/e000.asm`: the first digit is the hue, and the second is the brightness |
| Engines and windows | The colours in `tools/shade.py` |
| The dashboard | `tools/art.py`, then build with `--art` |

To give another ship a texture, add its number to `TEXTURED` in `tools/shade.py`. There are only sets of textures for grey (hue
E), cyan (7) and red (1), so it needs to be one of those colours, or needs a new set: see `TEXSET` in `mega65/extra.asm`.

## If it doesn't fit

There isn't much room left, as BASIC 65 programs have to end before `$F700`. The build stops with an error if anything is too
big. [MEMORY-MAP.md](MEMORY-MAP.md) has the limits, and how much room there is in each place.
