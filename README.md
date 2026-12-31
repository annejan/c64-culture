# Culture for the Commodore 64

128 slime mould cells grow on a microscope slide, in a PRG of 962 bytes.

![The network after 28 seconds](culture.png)

Each cell looks ahead, left and right, turns to the strongest trail, steps, and
leaves its own trail. How sharply the cells turn changes over time, so the
network never settles. An invisible needle falls through the culture and plays a note on
every vein it touches.

This is a C64 version of `culture.s`, a 446 byte PC boot sector from
[mbr-demos](https://github.com/annejan/mbr-demos).

## Keys

- Space scatters the colony.
- Any other key drops cells on the slide, at the place that key has on the
  keyboard. The columns from 1 to 0 fill the width of the slide.

## Run

`culture.prg` is ready to run: load it and type `RUN`, or use VICE:

    make run

The dice are the noise of SID voice 3. In an emulator, SID emulation must be on.
Without it, the colony stays a round blob.

Tested in VICE 3.10 as a PAL machine with an 8580 SID.

## Build

You need Java and [Kick Assembler](http://theweb.dk/KickAssembler/) 5.25. Put
`KickAss.jar` in `kickass/`, or give its path:

    make KICKASS=/path/to/KickAss.jar

The build fails if the PRG is larger than 1024 bytes.
