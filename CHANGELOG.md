# Changes

## 0.2.1

For real MEGA65s. Version 0.2 was reported to stay black after starting on an R3A and an R6, although it ran in Xemu. This hasn't
been confirmed as fixed yet: see [docs/HARDWARE.md](docs/HARDWARE.md)
* Asks for 40 MHz in the VIC's registers as well as with address 0. On real hardware, activity on the IEC bus can cancel the
  second of those, which would have left the game unpacking itself at 1 MHz
* Lets go of the IEC bus, and turns off interrupts from the Ethernet, UART and IEC controllers
* No longer lets interrupts happen while the C64's KERNAL is paged in
* Only switches to PAL if the MEGA65 isn't using it already
* The border changes colour as the game unpacks itself, so you can see that it's working, or where it stopped

## 0.2

New
* Station launches and docking go through a textured corridor, with ribs, strip lights, hazard stripes and a MEGA65 billboard
* Lasers fire bolts from each side in turn. Pulse lasers are red, beam lasers green, military lasers blue and mining lasers orange.
  The sound is in stereo, with a SID chip for each side. How often they fire and what they hit are the same as before
* Cobra Mk IIIs have textures: blue for traders, and red for pirates
* The planet has a surface, and is slightly flattened. It turns slowly rather than tumbling
* Stations have textures, and can be flown right up to and past. The original stops drawing them when their middle is behind you
* Ships and stations are solid and shaded, and hide what is behind them. Planets and suns hide the stars
* The menus, charts and briefings have the same cockpit surround as the space view
* Loading and saving work, and option 3 in the disk menu lists the commanders on the disk

Fixed
* The pace of the game changes gradually. A station's spin could suddenly speed up when part of it went off the screen
* Thin black gaps between the faces of distant stations
* Splinters are drawn properly. The original looks in the wrong place for their faces
* Some colours in the palette were overwritten as the game started

## 0.1

* The first version to run natively on the MEGA65, with a 256-colour space view, a new dashboard, and frames drawn in between
  the game's own steps so that everything moves smoothly
