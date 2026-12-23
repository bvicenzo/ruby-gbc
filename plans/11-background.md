# 11 — Background

**Status:** pending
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
- The references are PNG files of 160 × 144: grey, RGB, indexed and RGBA, with 1, 2, 4 or 8 bits, none interlaced (all
  542 in the collection were checked on 2026-12-23).

## Scope

In: `Ppu::Renderer`, `Ppu::BackgroundFetcher`, `Ppu::Picture`, the DMG palette, a picture comparison in
`spec/support/`, with the gem `chunky_png`.
Out: window (plan 12), objects (plan 13), exact mode 3 timing (plan 14), colour (plan 26).

## Design notes

- Drawing happens when a write would change the picture, and at the end of each line.
- A catch-up draws whole tiles where it covers them. The per-dot path does the rest and defines what is right.
- Two bytes of a tile become 8 colour numbers through a table indexed by byte, never by a shift of a varying amount.
- `Ppu::Picture` holds two buffers and the colours of the current palette, recomputed when BGP is written.
- The reference pictures are read with the gem `chunky_png`, a development dependency added by this plan (architecture
  decision 19).

## Tasks

- [ ] The picture comparison over `chunky_png`, which reports the first pixel that differs
- [ ] `Ppu::Picture`
- [ ] The fetcher and the per-dot path
- [ ] The whole-tile path, and a spec that runs both over the same lines
- [ ] SCX, SCY, both tile maps and both tile addressing modes; `LCDC.0` off

## Acceptance criteria

- [ ] Blargg's `halt_bug` and `cpu_instrs` match their reference pictures.
- [ ] The two paths draw the same pixels for every fine scroll and for register writes at every dot of a line.
- [ ] The whole-tile path is measured against the per-dot one and recorded.

## Open decisions

1. The DMG's shades. Recommendation: neutral greys by default.

## References

[Tile Data](https://gbdev.io/pandocs/Tile_Data.html), [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html),
[Scrolling](https://gbdev.io/pandocs/Scrolling.html), [Palettes](https://gbdev.io/pandocs/Palettes.html),
[Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html), [inherited findings](../docs/inherited-findings.md)

## Manual test

1. Run `bundle exec rake 'test_roms:compare[blargg/cpu_instrs/cpu_instrs.gb]'`. Expected: "identical", and two PNG files
   under `tmp/` that look the same.

## Jargon

- **Tile map**: the table that says which tile goes in each place.
- **Fine scroll**: the 0 to 7 pixels by which the first tile is cut.
