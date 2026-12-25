# Memory map

## The first 64K, while the game is running

| Address | What it's for | Room left |
|---|---|---|
| `$0400` - `$1D00` | The game's variables, font and tables | |
| `$1D22` - `$3FBA` | Game code, part 1. The laser variables and `LASND` are here | 70 bytes, up to `$4000` |
| `$4000` - `$4DFD` | Shading and texture code | 3 bytes, up to `$4E00` |
| `$4E00` - `$50FF` | List of faces for the current ship. Drawing a planet reuses this | |
| `$5100` - `$567F` | Tables and workspace for textures | |
| `$5680` - `$5F3F` | The C64 dashboard that the game draws on | |
| `$6A00` - `$CDD6` | Game code, part 2 | 42 bytes, up to `$CE00` |
| `$6D16` - `$7415` | The part of it that overlays replace | See below |
| `$D000` - `$D7F1` | Ship tables, the current ship, and some line drawing | 15 bytes, up to `$D800` |
| `$E000` - `$F6E8` | The MEGA65 screen code, and drawing in-between frames | 24 bytes, up to `$F700` |

`$4000` to `$5FFF` is cleared by the trading screens, so what goes there is copied back from attic RAM afterwards.

## Overlays, at $6D16 to $7415

| Overlay | Ends at | Room left |
|---|---|---|
| Corridor, hyperspace tunnel and laser bolts | `$739B` | 123 bytes |
| Close-up station | `$72B2` | 106 bytes, up to `$731C` |
| Planet, part 1 | `$71C1` | 597 bytes |
| Planet, part 2 | `$7169` | 685 bytes |
| Loading and saving | `$7400` | 22 bytes |

## The rest of the fast memory

| Address | What it's for |
|---|---|
| `$00000` - `$0FFFF` | What's above, and in the parts of it that the game can't see, ship data, music and overlays |
| `$12000` | Pixels for the text screens |
| `$1B000`, `$1B800` | Screen maps, which say which character goes where |
| `$1C000` | Struts for either side of the view |
| `$1D000` | Screen map for the text screens |
| `$1E000` | What the C64 dashboard looked like last time, to see what has changed |
| `$40000`, `$50000` | The two copies of the space view |
| `$49000` | The dashboard that's shown |
| `$59000` | The dashboard with everything switched off |
| `$FF81000` | Buffer for textures, in colour RAM |

## Attic RAM

| Address | What it's for |
|---|---|
| `$8000000` | What was in the REU in the C64 REU version, and some overlays |
| `$8040000` | Shading code, and the lists of faces |
| `$8100000` | Station texture. Banks 1 to 14 are the brightnesses |
| `$8200000` | Blue Cobra texture |
| `$8300000` | Red Cobra texture |
| `$8400000` | The planet: tables, surface, pictures, and code. See `planetgen.asm` |
| `$8500000` | Corridor texture, with the billboard in bank 15 |
| `$8710000` | The packed game, while it's starting |

## While it's starting

| Address | What it's for |
|---|---|
| `$2001` - `$F5DF` | The program. It has to end before `$F700`, so there are 289 bytes left |
| `$4000` - `$CEEE` | The loader, once it's unpacked. It has to end before `$CFF0`, as that's where `hook` goes |
| `$F700` - `$F997`, `$FD00` - `$FF97` | The unpacker's tables of probabilities |
| `$F9A0` - `$FCFC` | The unpacker, which has to end before `$FD00` |

The numbers are for version 0.2. BeebAsm prints most of them each time that you build.
