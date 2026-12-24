# 11 — Background

**Status:** done (2026-12-24)
**Depends on:** [10](10-ppu-registers-and-timing.md)
**Loop:** plan loop, correctness loop, performance loop for the tile path

## Goal

Draw the scrolling background into the frame buffer, a tile at a time where possible and dot by dot otherwise, and
compare pictures with the suites' references.

## In plain words

The first image. The background is a wall of small tiles, and the screen is a window sliding over it. We draw eight
pixels at once when nothing changes among them, and one by one when a game changes something in the middle.

## Context

- Tiles and maps: [Tile Data](https://gbdev.io/pandocs/Tile_Data.html),
  [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html). Scrolling: [Scrolling](https://gbdev.io/pandocs/Scrolling.html).
  The palette: [Palettes](https://gbdev.io/pandocs/Palettes.html). The fetcher and its queue:
  [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html).
- ruby-nes rebuilt its renderer several times before it was fast. Its final shape is the starting point here
  ([inherited findings](../docs/inherited-findings.md)): unrolled code for 8 pixels, tables computed when a register is
  written, the frame index handed in.
- The references are PNG files of 160 × 144: grey, RGB, indexed and RGBA, with 1, 2, 4 or 8 bits, none interlaced (541
  of the 542 in the collection, checked on 2026-12-23; the other is a logo in the folder of `bully`).

## Scope

In: `Ppu::Renderer`, `Ppu::BackgroundFetcher`, `Ppu::Picture`, the DMG palette, the blank picture of an LCD that is off,
a picture comparison in `spec/support/` with the gem `chunky_png`, and a rake task for it.
Out: window (plan 12), objects (plan 13), exact mode 3 timing (plan 14), colour (plan 26).

## When each thing happens in a line

> [Plan 14](14-mode-3-timing.md) measured all of this again, with objects in the lines. There every dot is one less, and
> most writes count from the dot before the CPU ends them, which gives the same pictures.

With no window and no objects, the PPU does the same thing at the same dot of every line. "Dot" is that of the line, as
in [plan 10](10-ppu-registers-and-timing.md), and `n` is the fine scroll, the low 3 bits of SCX.

| Dot | What happens |
|---|---|
| 84 | mode 3 is seen in STAT |
| 86 | the first pixel leaves the queue. It has 8, which nobody will see |
| 86 + 8k | the fetcher reads the number of the tile `k` from the map |
| 86 + 8k + 2, + 4 | it reads the two bytes of that tile's row |
| 86 + 8k + 7 | the queue is empty, and the 8 new pixels go into it |
| 94 + n + x | the pixel of column `x` comes out; the `n` before column 0 are dropped |

These are SameBoy's dots. When the CPU ends a write at the dot `d`, the new value counts from the dot `d` on:

| Register | Judge | If it counted from another dot |
|---|---|---|
| SCX | the 39 pictures of Gambatte's `scx_during_m3` with no objects | from `d` - 1, as SameBoy does, 2 of them fail; from `d` + 2, 6. They allow `d` + 1 too, and `d` is the nearest to SameBoy |
| SCY | the 12 of Gambatte's `scy` with no objects | from `d` + 1, 6 of them fail. They allow `d` - 1 too. SameBoy says `d` |
| BGP | Mealybug's `m3_bgp_change` | it fails. At `d` - 1 the screen has the old value and the new one joined by OR (decision 4) |
| LCDC | none yet: the ROMs about it have objects (plans 13 and 14) | SameBoy says `d`, and joins the values of bit 0 at `d` - 1 as with BGP |

## Design notes

- **Drawing happens when a write would change the picture, and when the frame ends** (decision 2).
- A catch-up draws whole tiles where it covers them. The per-dot path does the rest and defines what is right.
- Two bytes of a tile become 8 colour numbers through a table indexed by byte, never by a shift of a varying amount. The
  queue is one Integer, with 2 bits for each pixel.
- `Ppu::Picture` holds two buffers and the colours of the current palette, recomputed when BGP is written.
- `Ppu::Renderer` knows at which dot each write counts, so the `Ppu` only passes the write on, with its dot.
- The reference pictures are read with the gem `chunky_png`, a development dependency added by this plan (architecture
  decision 19).

## Tasks

- [x] The picture comparison over `chunky_png`, which reports the first pixel that differs, and `test_roms:compare`
- [x] `Ppu::Picture`
- [x] `Ppu::BackgroundFetcher`: SCX, SCY, both tile maps and both ways of numbering tiles
- [x] `Ppu::Renderer`: the per-dot path, `LCDC.0` off, and the dot of each write
- [x] The whole-tile path, and a spec that runs both over the same lines
- [x] The `Ppu` and the `Console`: the frame buffer, and the blank pictures
- [x] The ROMs in the suite

## Acceptance criteria

- [x] Blargg's `halt_bug` and `cpu_instrs` match their reference pictures.
- [x] So do `instr_timing` and both `mem_timing`, `firstwhite`, the 5 of scribbltests with a picture for the DMG,
      Mealybug's `m3_bgp_change`, and Gambatte's `scy` and `scx_during_m3` with no objects.
- [x] The two paths draw the same pixels for every fine scroll and for register writes at every dot of a line.
- [x] The whole-tile path is measured against the per-dot one and recorded.
- [x] Drawing allocates nothing.

## Decisions

1. **The DMG's shades are neutral greys.** They are a table given to the console, so another one needs no other change.
2. **Nothing is drawn at the end of each line.** The plan had that too. A frame with no writes is the same picture if
   all its lines are drawn at the end, and that saves 144 events.
3. **The first picture after the LCD is turned on is blank**, and so are all while it is off
   ([LCDC.7](https://gbdev.io/pandocs/LCDC.html#lcdc7--lcd-enable)). `firstwhite` judges it.
4. **For one dot, a write to BGP joins the old value and the new one.** The judges disagree here. Mealybug's pictures,
   which come with photographs of a console, and SameBoy have that dot. Eight of Gambatte's 17 `dmgpalette_during_m3`
   do not, and they differ from ours in that pixel of each line, and in nothing else. We follow the two that agree.
5. **The rake task takes the ROM from `ROM='...'`**, like the others, and not between brackets.
6. **`bully` does not pass, on purpose.** It asks for a RAM with random values at power on. Ours always starts the same,
   so that two runs are equal.
7. **SCX is compared with the count of dropped pixels in each dot, and not read once.** Pan Docs says that its low 3
   bits are only read when the line starts ([Scrolling](https://gbdev.io/pandocs/Scrolling.html)). SameBoy compares them
   in each of the first dots, and starts the count again if it passed the value. Gambatte's `scx_during_m3` decides for
   SameBoy: without that second count, some of its pictures are not the same.

## What was done

- The background is drawn, a tile at a time or dot by dot, and `Console#frame_buffer` has the picture.
- `rake test_roms:compare` and the suite compare screens with the reference pictures. 72 of them match: 12 ROMs one by
  one, and 60 of Gambatte in three families.
- Every write counts from the dot in which the CPU ends it. The refined plan had a rule for each register; starting to
  draw at the dot 86, as SameBoy does, made them one.
- Whole tiles take a third less time than dot by dot, under YJIT ([benchmarks](../docs/benchmarks.md#the-background)).

## References

[Tile Data](https://gbdev.io/pandocs/Tile_Data.html), [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html),
[Scrolling](https://gbdev.io/pandocs/Scrolling.html), [Palettes](https://gbdev.io/pandocs/Palettes.html),
[Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html), [inherited findings](../docs/inherited-findings.md)

## Manual test

1. Run `RUBYOPT=--yjit bundle exec rake test_roms:compare ROM='blargg/cpu_instrs/cpu_instrs.gb'`. Expected: "identical",
   and two PNG files under `tmp/pictures/` that look the same.

## Jargon

- **Tile map**: the table that says which tile goes in each place.
- **Fine scroll**: the 0 to 7 pixels by which the first tile is cut.
- **Fetcher**: the part of the PPU that reads tiles ahead of the pixels.
- **Pixel queue (FIFO)**: the pixels already read that wait for their turn to go to the screen.
