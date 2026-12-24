# 14 — Mode 3 timing

**Status:** pending
**Depends on:** [13](13-sprites-and-oam-dma.md)
**Loop:** correctness loop

## Goal

The exact length of mode 3 and the exact dot at which a write in the middle of a line takes effect.

## In plain words

Drawing a line takes longer when it holds more things. Games that change colours or scroll in the middle of a line
depend on that. This is the most delicate timing in the machine, so it has a plan of its own.

## Context

- Penalties for scroll, window and objects: [Mode 3 length](https://gbdev.io/pandocs/Rendering.html). The queue step by
  step: [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html). That page marks parts of itself as unconfirmed.
- Mealybug Tearoom has 24 pictures labelled `DMG-blob` and 2 labelled `DMG-CPU B`
  ([Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)). It has none labelled DMG-CPU C, our
  revision, so a difference may be the revision's and not a fault of ours.
- Mooneye's `intr_2_mode0_timing_sprites` checks the length with objects in many positions.

## Scope

In: the length of mode 3 used by STAT, the interrupt of mode 0 and the locks; register writes during mode 3 on the DMG.
Out: the CGB's differences (plan 26).

## Design notes

- The length is computed when the line starts, so that the deadline of mode 0 is known. A write during mode 3 draws up
  to its dot and computes it again.
- The per-dot path becomes the reference model of the queue. The whole-tile path stays for what no write interrupts.
- This plan is work for the autonomous loop: one failing ROM at a time, stopping after three failed attempts at one.
- Most of Mealybug's `m3_*` ROMs put an object in every line to move the timing, so what they say of SCX, SCY and LCDC
  counts only after plan 13. Plan 11 has the dots to confirm: SameBoy says that SCX is seen a dot before ours, and
  Gambatte's pictures say that it is not.
- Plan 12 left three rules of SameBoy about the window for this plan, with the judges found by a prototype:
  - when WX comes to be the next column while the window is already there, and a tile is about to start, a pixel of the
    colour number 0 enters the line, and moves the rest (`m3_wx_4_change`, `m3_wx_5_change`);
  - the window also starts if WX is one less than the next column, unless WX was written in the dot before
    (`m3_lcdc_win_en_change_multiple_wx`);
  - with the window off in LCDC, a pixel of the colour number 0 enters where the window would have started at the start
    of a tile ([Window](https://gbdev.io/pandocs/Window.html); the same ROM).

  Even with the three, `m3_lcdc_win_en_change_multiple_wx` differed in 45 pixels. SameBoy also drops one pixel fewer when
  the fine scroll is 7 and a write makes the window start in the last of the dots that look for it, and says that it does
  not know why. No picture judges that. With WX = 0 all the time the rule does not apply, and `m3_window_timing_wx_0`
  shows it.
- No picture judges the dot in which a line is compared with WY, which is the 1 of SameBoy.
- Plan 13 left what the objects do to the time of a line, and what depends on it: all of Mealybug's pictures with
  objects, Gambatte's `*spx*` pictures, and 45 of its `sprites` ROMs. So do writes to LCDC and to the palettes of the
  objects in the middle of a line, and what the PPU reads if an OAM DMA runs in mode 3 (`strikethrough`, which differs
  in 7 pixels; [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html)). Gambatte's `oamdma/late_sp*` judge from which
  dot on the PPU finds no object.
- Gambatte's `window/arg/late_wy_*` judge the exact dot at which WY counts, through the length of mode 3.

## Tasks

- [ ] The scroll, window and object penalties
- [ ] Writes to SCX, SCY, WX, LCDC, BGP and OBP during mode 3
- [ ] `rake test_roms:report`, which writes the results table of `docs/test-roms.md`
  - Gambatte's `tima`, `div` and `serial` and GBMicrotest's timer ROMs, which plan 07 tried by hand, are in it

## Acceptance criteria

- [ ] All of Mooneye's `acceptance/ppu` for the DMG passes.
- [ ] At least the Mealybug ROMs on BGP, OBP0, SCX, SCY and the window match the `DMG-blob` pictures. Each one that does
  not has a known gap with what is understood of it.
- [ ] No reference picture or expected result was edited.

## Open decisions

1. How many of the Mealybug pictures are required to close the plan. Recommendation: the list above, and review the rest
   with the user.

## References

[Rendering](https://gbdev.io/pandocs/Rendering.html), [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html),
[STAT](https://gbdev.io/pandocs/STAT.html),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests),
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) 8.12

## Manual test

1. Run `bundle exec rake test_roms:report`. Expected: the PPU table of `docs/test-roms.md`, with the passing count of
   the plan.
2. Run the comparison for `m3_scx_low_3_bits`. Expected: "identical".

## Jargon

- **Penalty**: dots during which no pixel comes out.
- **FIFO**: a queue, first in, first out.
