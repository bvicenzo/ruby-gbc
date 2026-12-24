# 12 — Window

**Status:** pending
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
([Mode 3 length](https://gbdev.io/pandocs/Rendering.html)).

## Scope

In: the window in both drawing paths, its row counter, the DMG's cases for WX.
Out: writes in the middle of a line beyond those rules (plan 14).

## Design notes

- `Ppu::WindowPosition` owns the condition and the row counter, so the renderer only asks from which column the window
  is drawn.
- A line is a stretch of background and a stretch of window. Each uses the whole-tile path with its own first tile.
- `Ppu::Renderer#draw_dot` relies on the queue never being empty when a pixel is due, which the window breaks. This plan
  brings those conditions: take a pixel only from a queue that has one, fill the queue only after the fetcher's last
  read, and move on only with a full queue.

## Tasks

- [ ] `Ppu::WindowPosition`
- [ ] The window in the per-dot path, then in the whole-tile path
- [ ] `LCDC.5`, `LCDC.6`, and `LCDC.0`, which hides the window too on the DMG

## Acceptance criteria

- [ ] Both paths draw the same for every WX, with the window turned on and off between lines.
- [ ] Mealybug's `m2_win_en_toggle` matches the `DMG-blob` picture.

## Open decisions

1. Whether the glitches of WX 0 and 166 belong here or in plan 14. Recommendation: here if a judge of this plan shows
   them, else plan 14.

## References

[Window](https://gbdev.io/pandocs/Window.html), [LCDC](https://gbdev.io/pandocs/LCDC.html),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='mealybug-tearoom-tests/ppu/m2_win_en_toggle.gb'`. Expected: "identical".

## Jargon

- **Layer**: an image drawn over another.
