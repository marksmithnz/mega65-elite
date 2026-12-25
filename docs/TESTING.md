# Testing

## What was tested for 0.2

All of this was in Xemu, using a small stand-in for the MEGA65's ROM, by scripts that press keys, read the game's memory and take
screenshots:

* Four minutes of random play, with ships appearing, fighting, and changing between views and screens
* Launching, and docking with the docking computer, at both kinds of station
* Hyperspacing to another system
* Saving a commander, listing the disk, and loading it again
* Flying close to a station from every side, and into the planet
* Gauges, compass and scanner: speed, roll, shields and energy
* Cobras from many angles and distances
* All four lasers, with a recording of the sound to check the pitch and stereo

The scripts depend on a patched copy of Xemu, so they aren't included. It has also been played in Xemu with the real MEGA65 ROM.

## What hasn't been tested

* A real MEGA65. The unpacker, DMA lists and disk code are the most likely to behave differently
* A real floppy disk
* Playing for a long time: missions, all of the galaxies, and the rarer ships

## What to check after changing something

Start with `python build.py --max`, which gives you every kind of equipment.

1. The title screen's Cobra spins up, and has its textures
2. The corridor is smooth, and the first view of space has no rubbish in it
3. **The gauges, scanner and compass all work.** They're easy to break without noticing
4. The dashboard's metalwork is grey. Odd colours mean something was overwritten as the game started
5. Fly round the station, and up close to it
6. Fire each laser, in each view
7. Dock, and look through all of the screens
8. Save, load, and hyperspace
