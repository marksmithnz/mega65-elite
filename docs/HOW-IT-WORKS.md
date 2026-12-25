# How it works

This is about the new parts. For the game itself, see Mark Moxon's
[deep dives](https://elite.bbcelite.com/deep_dives/). File names are in the `mega65` folder unless it says otherwise.

## The screen

The screen is 320 x 200 in the MEGA65's full-colour character mode, so each pixel is a byte. A colour is a hue (the top four bits)
and a brightness (the bottom four), which makes shading easy: darker is just a smaller number. The palette is in
`elite-m65-data.asm`.

The space view is 256 x 144. Its characters go down each column rather than along each row, so going down a line means adding 8
to the address. That's what lets the DMA controller draw a column in one go. There are two copies, one shown while the other is
drawn. (`e000.asm`)

The game still draws its gauges and scanner on a C64 bitmap that's never shown. `DASHBOARD` compares that with the original, and
wherever they differ, it draws on top of the new artwork. The C64's colour tables are part of this, so they have to stay.

## Smooth motion, at the original's pace

In the original, things move by a set amount each time round the main loop, so drawing faster would make the game faster. Here the
main loop runs at the speed it always did, and the time that's left over goes into drawing frames in between.

* `tcalc.asm` works out how long the original would have taken to draw what's on the screen, by counting ships, lines and so on.
  `GLIDE` smooths that out so the pace doesn't jump
* `mid.asm` draws each frame part of the way between the last two steps of the game. If the corners of a ship were on the screen both
  times then it slides those along. Otherwise, it works out the ship's position and draws it from scratch
* `SHOWIRQ` shows finished frames at regular intervals

## Solid ships

`tools/shade.py` works out each ship's faces when the game is built. The original only has edges, and which faces are next to
them, so this follows the edges round to find the corners. It also spots windows and engines, and gives them colours.

In the game, `shade.asm` goes through the faces that point towards us, works out the brightness of each from its angle, and fills it
in. Ships are drawn from the furthest to the nearest.

## Textures

The DMA controller can copy a line of pixels while stretching it, but it can't turn it or change its brightness. So:

* There's a copy of each texture for every brightness, for three sizes, and with the rows and columns swapped. The game makes
  these when it starts (`elite-m65-texgen.asm`)
* A face is drawn in two steps. Each row of the texture is stretched and moved sideways into a buffer, and then each column of
  that is stretched onto the screen. Together they can turn and slant it in any way (`texture.asm`)
* The buffer is in a part of the colour RAM that isn't shown, as the DMA controller can read and write it quickly

Stations that are very close have their own code, as their corners can be behind us: `near.asm`, `near2.asm` and `near3.asm`.

## The planet

`planetgen.asm` makes the surface when the game starts, from random hills at several sizes, with craters added on top. It makes
tables for wrapping that round a globe, and `planet.asm` uses them to paint four pictures of the planet at different
stages of its turn. Showing it is then a matter of stretching and turning a picture, as with any other texture.

## The corridor

In a straight corridor, everything in one column of a wall is the same distance away, and so is everything in one row of the floor.
So each of those is a single DMA copy, with the size, brightness and part of the texture all coming from one division. That gives
true perspective, at 50 frames a second. The ceiling is the floor drawn upside down. (`TNBAY` in `tunnel.asm`)

## Lasers

Each side has a counter that says how far its bolt has got. A bolt is a few lines that meet at the front, white in the middle and
dimmer towards the edges. The MEGA65 has four SID chips. The game's own sounds and music use the first, and each laser has one
of the others, which gives it stereo. `LASND` slides the pitch down 50 times a second. (`laser.asm`, `lasli.asm`)

## Overlays

There's more code than there is memory, so parts of it take turns. The planet, corridor, close-up station, laser and disk code all
run at `$6D16`, where the code for the trading screens normally is. `OVGET` swaps them, which the DMA controller does so
quickly that it can happen several times a frame. `SMOOTHA` is that address.

## Loading and saving

`disk.asm` talks to the floppy controller directly rather than using the KERNAL, whose memory the game needs. It only knows
about 1581 disks, and PRG files.

## The packer

`tools/pack.py` finds repeats, and then codes each choice as a fraction of a bit, depending on how likely it is. It averages two
estimates of that, one that adapts quickly and one that adapts slowly. The unpacker is in `elite-m65-high.asm`, and
uses the MEGA65's hardware multiplier.
