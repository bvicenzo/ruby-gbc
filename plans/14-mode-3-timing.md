# 14 — Mode 3 timing

**Status:** in progress (base 3c04e0e)
**Depends on:** [13](13-sprites-and-oam-dma.md)
**Loop:** correctness loop

## Goal

The exact length of mode 3 and the exact dot at which a write in the middle of a line takes effect.

## In plain words

Drawing a line takes longer when it holds more things. Games that change colours or scroll in the middle of a line
depend on that. This is the most delicate timing in the machine, so it has a plan of its own.

## Context

- Penalties for scroll, window and objects: [Mode 3 length](https://gbdev.io/pandocs/Rendering.html#mode-3-length). The
  queue step by step: [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html). That page marks parts of itself as
  unconfirmed.
- Mealybug Tearoom has 24 pictures labelled `DMG-blob` and 2 labelled `DMG-CPU B`
  ([Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)). It has none labelled DMG-CPU C, our
  revision, so a difference may be the revision's and not a fault of ours.
- Mooneye's `intr_2_mode0_timing_sprites` checks the length with objects in many positions.

## Scope

In: the length of mode 3 used by STAT, the interrupt of mode 0 and the locks; register writes during mode 3 on the DMG;
what the boot ROM leaves in video RAM.
Out: the CGB's differences (plan 26).

## How the PPU knows when a line ends

It does not compute it. A formula would have to repeat all that delays a pixel: the scroll, the window, up to 10
objects, and every write in the middle of the line. The renderer already does all that, so it is the one that is asked.

- A read of STAT, or an access to video RAM or OAM, before the dot 253 of a line needs no answer: no line is shorter.
  After it, the renderer draws up to that dot, and says whether the line is over.
- The interrupt of mode 0 needs the answer before it happens. So the PPU sets its next event for the first dot in which
  the line could end, as if nothing else would delay it. If by then something has, it sets another. An object or a
  window costs one more event, and most lines need one.

## When a tile and an object are read

The dots count from the one in which the fetcher starts. Each read takes two dots, and what counts is the second. The
order of the reads is that of [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html#fifo-pixel-fetcher), and the dots are
SameBoy's ([display.c](https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), `advance_fetcher_state_machine` and
`GB_display_run`). Mealybug's `m3_lcdc_tile_sel_change` and `m3_lcdc_obj_size_change` judge them.

| Dot | Tile of the background or of the window | Object, from when the queue has pixels and the tile is ready |
|---|---|---|
| 0 | | |
| 1 | its number, from the map | the number of its tile and its attributes |
| 3 | its low byte | |
| 4 | | its low byte |
| 5 | its high byte; then the row goes into the queue, if this is empty | |
| 6 | the first of those pixels comes out | its high byte, and the next pixel comes out |

An object stops the pixels when the next one to come out is its first column. First the fetcher finishes its tile, and
then the object takes 6 dots.

## When a write counts

The CPU ends a write in a dot, and the PPU sees the new value near it:

| Register | From which dot on |
|---|---|
| SCX, SCY, LCDC, BGP, OBP0, OBP1 | 1 before the end of the write |
| WX, WY | the end of the write |
| WY and the window bit of LCDC, for the frame to reach the window | 1 after the end of the write |

- In the dot before a palette counts, the screen has the bits of the old value and of the new one.
- The background and the objects go off a dot sooner if the first pixel of the line is about to come out. So do the
  objects while one is being read, and that one is given up.

These are the instants of SameBoy ([sm83_cpu.c](https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c),
`cycle_write`), but for SCX, which it has a dot sooner, and for the background's bit, which it has as a palette. There
the pictures decided.

## Three more rules of the window

All of them are SameBoy's, and each has a picture of Mealybug that needs it:

- **A window that is one column late starts all the same**, unless WX was written in the dot before. The screen then
  goes a pixel behind the PPU until the end of the line (`m3_lcdc_win_en_change_multiple_wx`).
- **When WX comes to be the next column with the window already there**, and a tile is about to start, a pixel of the
  colour number 0 enters the line (`m3_wx_4_change`, `m3_wx_5_change`).
- **When the window is off in LCDC, and a tile ends just where it would start**, a pixel of the colour number 0 enters
  too ([Window](https://gbdev.io/pandocs/Window.html)), unless it went off while its first tile was being read.

## Design notes

- The dot-by-dot path is the model of the queue. The whole-tile path stays for what no write, object or window
  interrupts.
- The renderer becomes three: the queue with its fetcher, the reading of the objects, and the line that joins them.
- The first line after the LCD goes on is drawn too, though nobody sees it, because a program can measure it.

## Tasks

- [x] What the boot ROM leaves in video RAM
- [x] The queue and its fetcher, with the reads in their second dot
- [x] The reading of the objects, and the time it takes
- [x] When each write counts
- [x] The rules of the window
- [x] The end of the line in STAT, in the locks and in the interrupt of mode 0
- [x] The first line after the LCD goes on
- [x] `rake test_roms:report`, which writes the results table of `docs/test-roms.md`
  - Gambatte's `tima`, `div` and `serial` and GBMicrotest's timer ROMs, which plan 07 tried by hand, are in it

## Acceptance criteria

- [x] All of Mooneye's `acceptance/ppu` for the DMG passes, and the ROMs of wilbertpol's older Mooneye about it.
- [x] GBMicrotest's ROMs about mode 0, the objects and the window pass.
- [x] 23 of the 24 `DMG-blob` pictures of Mealybug match. The other has a known gap.
- [x] Gambatte's `*spx*` pictures for the DMG match.
- [x] Both drawing paths agree with a write at every dot, with objects and the window.
- [x] No reference picture or expected result was edited, and drawing allocates nothing.

## Decisions

1. **The renderer says when a line ends**, and there is no formula. The architecture had it as a hypothesis that the
   length would be computed when the line starts. A read of STAT near the end of a line now draws up to it.
2. **23 of Mealybug's 24 pictures are required.** The plan asked how many. In the last one, 3 pixels differ.
3. **What the boot ROM leaves in video RAM comes from plan 33 to here.** The ROMs of Mealybug with objects use one of
   its tiles. It is the logo, which we unpack from the header of the cartridge as the boot ROM does, and the 8 bytes of
   the sign after it ([Bootstrap ROM](https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM)).
4. **The first line after the LCD goes on starts to be drawn 2 dots later than the others.** GBMicrotest's
   `int_hblank_*` measure that line, and `hblank_int_*` the others; no other value suits both.
5. **What is left are limits of one dot between two events of the CPU**, and they stay as known gaps: a write to IF, or a
   HALT, in the machine cycle in which mode 0 starts. In a prototype, the rules of SameBoy for them gained as many ROMs
   of Gambatte as they lost.
6. **`strikethrough` stays a known gap.** An object that reads what an OAM DMA is copying, as Pan Docs says
   ([OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html)), did not change its picture in a prototype.

7. **After an OAM DMA the PPU finds no object for 2 dots more.** Gambatte's `oamdma/late_sp*` judge it, with 14 of the
   16.
8. **`rake test_roms:report` counts, and does not replace the list by hand.** The numbers come from the ROMs, and the
   reasons from people.

## What was done

- A line now takes the time that it takes on the hardware. All of Mooneye's `acceptance/ppu` passes, the older Mooneye's
  47 too, and 166 of GBMicrotest.
- 23 of Mealybug's 24 pictures match; 6 did before. So do 47 more of Gambatte's.
- The renderer became three classes: `Renderer`, `LineDrawer` and `PixelQueue`. The objects are read by `ObjectReader`.
- `rake test_roms:report` counts what passes in 15 groups of ROMs, and takes a minute.
- Most frames are drawn faster than before, and those full of objects slower
  ([benchmarks](../docs/benchmarks.md#the-length-of-a-line)).

## References

[Rendering](https://gbdev.io/pandocs/Rendering.html), [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html),
[STAT](https://gbdev.io/pandocs/STAT.html), [Window](https://gbdev.io/pandocs/Window.html),
[SameBoy](https://github.com/LIJI32/SameBoy/tree/master/Core),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests),
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[GBMicrotest](https://github.com/aappleby/GBMicrotest),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) 8.12

## Manual test

1. Run `RUBYOPT=--yjit bundle exec rake test_roms:report`. Expected: the PPU table of `docs/test-roms.md`, with the passing count of
   the plan.
2. Run `bundle exec rake test_roms:compare ROM='mealybug-tearoom-tests/ppu/m3_scx_low_3_bits.gb'`. Expected:
   "identical".

## Jargon

- **Penalty**: dots during which no pixel comes out.
- **FIFO**: a queue, first in, first out.
