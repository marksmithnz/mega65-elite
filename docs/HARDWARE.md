# Trying it on a real MEGA65

Version 0.2 ran in Xemu, but stayed black after starting on real machines:

* R6, ROMs 920413 and 920422
* R3A, PAL, core 0.97, ROM 920418

Version 0.2.1 changes the things that looked most likely to matter, from reading the 0.97 core's source. It hasn't been confirmed on
hardware yet. If you can try it, please open an issue and say what happens, even if it works.

## What you should see

The border changes colour as the game starts. In Xemu it takes about ten seconds to get to the title screen. Please give it a minute.

| Border | What's happening |
|---|---|
| Blue | The program has started, and is unpacking the first part of itself |
| Orange | Setting up memory, and unpacking the artwork |
| Green | Making the planets |
| Cyan | Making the textures for the station and the Cobras |
| Purple | Unpacking the game itself, and starting it |
| Black, with the cockpit | The title screen |

## What to report

* The last colour you saw, and whether it stopped there or was just slow. Roughly how long did each colour last?
* If the border went black after purple, whether the rest of the screen stayed black too
* The board (R3A, R6...), core, ROM, and whether it was set to PAL or NTSC
* How you started it: from the D81, or sent over with M65Connect or etherload
* Whether anything was plugged in to the disk drive (IEC) port, and whether it's different with nothing there

## What might be different from Xemu

* **CPU speed.** `POKE 0,65` asks for 40 MHz, but the core can cancel that when the IEC bus is in use (`iec_bus_slowdown` in
  gs4510.vhdl, turned on with bit 1 of $D7F1). The speed then depends on bit 6 of $D031 and $D054, and 0.2 cleared both, which means
  1 MHz. Xemu doesn't do this. With Xemu changed to do the same, 0.2 stays black for minutes, and 0.2.1 starts normally. What
  isn't known is whether bit 1 of $D7F1 is on in practice: it's off after a reset, so something like the ROM would have to set it.
* **Interrupts.** The Ethernet, UART and IEC controllers can all cause IRQs, and Xemu doesn't have them all.
* **Attic RAM.** Xemu makes it as fast as chip RAM. It's slower on a real MEGA65, which should add a second or so to the start.

These were checked against the core's source and look the same: the multiplier and divider, DMA lists, 32-bit pointers, raster
interrupts, the CPU port, and the full-colour screen's settings. It also starts in Xemu when all of memory is filled with random
numbers first.
