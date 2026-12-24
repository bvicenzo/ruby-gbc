# 12 — Window

**Status:** done (2026-12-24)
**Depends on:** [11](11-background.md)
**Loop:** plan loop, correctness loop

## Goal

The window layer: when it starts, which of its rows is drawn, and what it costs in time.

## In plain words

Many games keep a status bar that does not scroll. That is the window, a second layer laid over the background from a
chosen point on.

## Context

[Window behavior](https://gbdev.io/pandocs/Window.html): WX is the position plus 7; the condition on WY is remembered
for the rest of the frame; the window counts its own rows, only on lines where it was drawn; WX of 0 and of 166
misbehave on the DMG. Starting the window costs 6 dots of mode 3
([Mode 3 length](https://gbdev.io/pandocs/Rendering.html#mode-3-length)).

## Scope

In: the window in both drawing paths, its row counter, the DMG's cases for WX.
Out: writes in the middle of a line beyond those rules (plan 14); the 6 dots in the mode that STAT says (plan 14).

## When the window starts

Three things decide it, all in `Ppu::WindowPosition`:

1. **The frame reached the window.** At the dot 1 of each line, and at each write to WY or LCDC, the PPU compares WY
   with the line. If they are equal and the window is on in LCDC, the answer is yes until the frame ends.
2. **The line reached the window.** The next pixel to come out is the one of the column WX - 7, and the window is on.
3. **The window is not being drawn already.** Turned off and on, it can start again in the same line, at a new WX, and
   uses one more row.

Then the queue is emptied, the fetcher starts again with the first tile of the window, and the next pixel comes out 6
dots later. The window counts one more row. From there to the end of the line the fetcher reads the window, unless a
program turns it off: then the next tile it reads is of the background again.

Two values of WX are special:

- **WX = 0** asks for a column before the first that exists. The window starts while the first pixels are dropped, so
  the fine scroll of the background cuts it too, and that takes 1 dot more.
- **WX = 166** is a column that is about to come out when the line is over. The window *waits*: it starts with the next
  line, from its second tile on, and covers it all. While it waits, turning it off and on in LCDC counts one more row.

## Design notes

- `Ppu::WindowPosition` owns the condition and the row counter, and says in which column the window starts. It knows no
  dots: the renderer tells it when a line starts and ends.
- `Ppu::BackgroundFetcher` reads either layer: they differ only in the map, the row and the column.
- The dot-by-dot path is where the window starts. The whole-tile path needs only to know that it does not start among
  its 8 pixels, and then draws tiles of either layer.
- The queue can now be empty when a pixel is due. A pixel is taken only from a queue that has one, and the queue is
  filled only after the fetcher's last read.

## Tasks

- [x] `Ppu::WindowPosition`
- [x] The window in the fetcher
- [x] The window in the per-dot path, then in the whole-tile path
- [x] `LCDC.5`, `LCDC.6`, and `LCDC.0`, which hides the window too on the DMG
- [x] The ROMs in the suite

## Acceptance criteria

- [x] Both paths draw the same for every WX, with the window turned on and off between lines, and with a write at every
      dot of a line.
- [x] Mealybug's `m2_win_en_toggle` matches the `DMG-blob` picture. So do `m3_window_timing`, `m3_window_timing_wx_0`,
      `m3_lcdc_win_en_change_multiple` and `m3_wx_6_change`.
- [x] So do the 18 of Gambatte's `window/on_screen` with a picture for the DMG, and both of turtle-tests.
- [x] No picture of plan 11 changes.
- [x] Drawing allocates nothing.

## Decisions

1. **WX = 166 and WX = 0 belong here.** The plan asked whether a judge shows them. Gambatte has 14 pictures of the
   first, and Mealybug one of the second.
2. **For WX = 166 we follow what Gambatte's pictures show**, and not SameBoy, which has a note that its code for this is
   not how the hardware works. A prototype with SameBoy's rules failed 5 of the 18 pictures; with the rule above all of
   them pass. It is the rule of the
   [Gambatte emulator](https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/video/ppu.cpp)
   (`winDrawState`), whose authors wrote those ROMs.
3. **The frame reaches the window only while the window is on in LCDC.** Pan Docs does not ask for that
   ([Window](https://gbdev.io/pandocs/Window.html)); SameBoy and Gambatte do. No picture that we have tells them apart.
4. **WY is compared at a write too.** Pan Docs has the comparison only when a line starts. Mealybug's `m2_win_en_toggle`
   fails without the other, and SameBoy does the same. The exact dot at the start of a line, 1, is SameBoy's; no picture
   judges it.
   [Plan 14](14-mode-3-timing.md) found ROMs that judge it: it is the dot 0, and the comparison after a write comes a dot
   later.
5. **A write to WX counts one dot later than the other registers.** Mealybug's `m3_wx_6_change` fails with a dot more
   and with a dot less.
6. **With WX = 0, a fine scroll of `n` cuts `n` + 1 pixels more, and not `n`.** Pan Docs says that the window goes
   `SCX % 8` pixels to the left. In SameBoy's count it is one more, because the pixel that ends the fine scroll is
   dropped too. Mealybug's `m3_window_timing_wx_0`, which has the 8 fine scrolls, passes with SameBoy's count and fails
   with the other.
7. **What happens when WX changes with the window already there, or passes it by one, is for plan 14.** SameBoy has three
   more rules, listed there with the ROMs that need them.

## What was done

- The window is drawn over the background, in both paths. 25 more screens match their pictures: 5 of Mealybug, the 18 of
  Gambatte and the 2 of turtle-tests.
- `Ppu::WindowPosition` has all that is odd about WX and WY, and the renderer only asks it for a column and a row.
- Drawing takes about a tenth more time, window or not ([benchmarks](../docs/benchmarks.md#the-window)).

## References

[Window](https://gbdev.io/pandocs/Window.html), [LCDC](https://gbdev.io/pandocs/LCDC.html),
[Rendering](https://gbdev.io/pandocs/Rendering.html),
[SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/display.c),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='mealybug-tearoom-tests/ppu/m2_win_en_toggle.gb'`. Expected: "identical".

## Jargon

- **Layer**: an image drawn over another.
- **Window**: the layer that does not scroll. It starts at a point of the screen and covers all that is right and below.
