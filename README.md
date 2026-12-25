# Elite for the MEGA65

Version 0.2

Commodore 64 Elite, running natively on the MEGA65: 256 colours, solid textured ships, and a space view that's redrawn 50
times a second.

![The launch corridor](docs/images/corridor.png)

**This repository doesn't contain Elite.** It has the new MEGA65 code, and a build script that applies it to your own copy of
[Mark Moxon's documented source](https://github.com/markmoxon/elite-source-code-commodore-64) for the C64 version. See
[Whose is this?](#whose-is-this)

## What's new compared with the C64

* **Solid, shaded ships**, with textures on the stations and on Cobra Mk IIIs (blue for traders, red for pirates)
* **Planets with a surface**: craters, plains and ice caps, on a slightly flattened, slowly turning globe. You can still crash into them
* **50 frames a second** most of the time. The game itself still runs at the pace of the original
* **A launch corridor** with an industrial look and a billboard, and a hyperspace tunnel
* **Laser bolts** that fire from each side in turn, with stereo sound
* **A new dashboard**, with a cockpit surround on every screen
* **Loading and saving** on a 1581 disk image

| | |
|---|---|
| ![Cobras](docs/images/cobra.png) | ![Station](docs/images/station.png) |
| ![Lasers](docs/images/lasers.png) | ![Planet](docs/images/planet.png) |

[CHANGELOG.md](CHANGELOG.md) has the details.

## Building it

You need Python 3, [BeebAsm](https://github.com/stardot/beebasm) (put `beebasm.exe` in this folder), and the original source:

    git clone https://github.com/markmoxon/elite-source-code-commodore-64
    python build.py

That makes `elite65.prg`, `elite65.d81`, and an empty disk for your commanders, `commanders.d81`. There's more in
[docs/BUILDING.md](docs/BUILDING.md).

## Running it

In [Xemu](https://github.com/lgblgblgb/xemu), either of these:

    xmega65 -8 commanders.d81 -prg elite65.prg
    xmega65 -8 elite65.d81 -autoload

Or drop `elite65.prg` onto the Xemu window and choose "Run/inject as PRG". You don't need C64 mode. It takes about ten
seconds to start, while the game unpacks itself and makes its textures. The border changes colour as it goes.

## Keys

As on the C64. With Xemu's default keyboard, keys are where they would be on a Commodore keyboard, so `@` (the disk menu) is
the `[` key on a US layout.

| Docked | | In flight | |
|---|---|---|---|
| F1 | Launch | S / X | Dive / climb |
| 4, 5 | Charts | < / > | Roll |
| 6, 7, 8, 9 | Data, prices, status, inventory | Space / ? | Faster / slower |
| Cursor keys | Move the chart cross-hairs | A | Fire |
| D | Distance to the system | T, M | Target and fire a missile |
| @ | Load, save, and list the disk | H, J | Hyperspace, in-system jump |
| | | F1, F3, F5, F7 | Views |

Save on `commanders.d81` rather than `elite65.d81`, as the build makes a new `elite65.d81` every time.

## Known limits

* Version 0.2 stayed black on real MEGA65s. Version 0.2.1 has changes that should help, but has only been tried in Xemu so far.
  If you try it, please say how it goes: [docs/HARDWARE.md](docs/HARDWARE.md) says what to look for.
* PAL (50 Hz) only. The game switches the MEGA65 to PAL when it starts.
* It can drop to 25 frames a second when several Cobras are close, or when a station and a planet are both close.
* Only stations and Cobra Mk IIIs have textures so far. Ships in the mission briefing and game over screens are still wireframes.
* Loading and saving have only been tried with disk images, not a real floppy.

## Documentation

| | |
|---|---|
| [CHANGELOG.md](CHANGELOG.md) | What changed in each version |
| [CREDITS.md](CREDITS.md) | Who made all of this possible |
| [docs/BUILDING.md](docs/BUILDING.md) | Building it, and changing textures, colours and planets |
| [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) | How the graphics, timing and sound work |
| [docs/MEMORY-MAP.md](docs/MEMORY-MAP.md) | What is where in memory, and how much room is left |
| [docs/HARDWARE.md](docs/HARDWARE.md) | Trying it on a real MEGA65, and what to report |
| [docs/TESTING.md](docs/TESTING.md) | What has been tested, and what to check after a change |

## Whose is this?

Elite is copyright David Braben and Ian Bell. The commentary in the source that this builds on is copyright Mark Moxon. This is an
unofficial fan project, made for fun. It isn't connected with, or endorsed by, any of them, or the MEGA65 project.

The original source comes without a licence, and its README asks people not to do more than read and fork it. That's why it isn't
included here, and why there is no licence file: some of the new code is a modified version of the original's, so it isn't
all ours to license. The ready-to-run files on the Releases page are free and non-commercial, and will be removed if the rights holders ask.

If you own any part of this and would like something changed or removed, please open an issue.
