# 10 — PPU registers and timing

**Status:** pending
**Depends on:** [07](07-timer-and-divider.md)
**Loop:** plan loop, correctness loop

## Goal

The PPU's clock without its pixels: modes, LY, STAT and its interrupt, VBlank, VRAM and OAM with their locks, and
`Console#run_frame`.

## In plain words

The picture processor has a strict routine: look for sprites, draw a line, rest, 144 times, then a longer pause. Games
follow this routine closely. We build the routine first, with a blank screen, and draw afterwards.

## Context

- 154 lines of 456 dots; the modes and their durations: [Rendering](https://gbdev.io/pandocs/Rendering.html).
- LY, LYC, STAT and line 153, where LY reads 0 early: [LCD Status Registers](https://gbdev.io/pandocs/STAT.html). The
  STAT line and its blocking: [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html). The DMG's spurious
  interrupt on a write to STAT is on the same STAT page.
- Cycle tables of LY, STAT and IF for each model:
  [TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf), 8.8 to 8.12.
- VRAM is locked in mode 3, OAM in modes 2 and 3:
  [Accessing video memory](https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html). Turning the LCD off:
  [LCD Control](https://gbdev.io/pandocs/LCDC.html).

## Scope

In: `Ppu`, `Ppu::FrameTiming`, `Ppu::StatInterrupt`, `Ppu::VideoMemory`, `Ppu::ObjectMemory`, the registers
`$FF40-$FF4B` except DMA, `Console#run_frame`, the post-boot state of the PPU.
Out: pixels (plans 11 to 13), mode 3 longer than its minimum (plan 14), the OAM corruption bug (backlog).

## Design notes

- Position is arithmetic: dots since the LCD was turned on give the line and the dot. Reading LY or STAT computes them
  and draws nothing (architecture decision 8).
- The STAT interrupt is one line, the OR of its enabled sources; a rising edge requests it.
- The PPU's deadline is the earliest of VBlank and the next rising edge of the STAT line under the current settings.
- Mode 3 lasts 172 dots here, behind a method that plan 14 replaces.
- `Ppu::VideoMemory` and `Ppu::ObjectMemory` take the place of `Bus::Unmapped`, which answers for `$8000-$9FFF` and
  `$FE00-$FEFF` since plan 02.
- `run_frame` returns at VBlank. With the LCD off there is none, so it returns after 70 224 dots.

## Tasks

- [ ] `Ppu::FrameTiming`: line, dot and mode at a dot
- [ ] `Ppu::StatInterrupt`: sources, blocking, the DMG's spurious request
- [ ] VRAM and OAM with their locks
- [ ] `$FEA0-$FEFF`: `$FF` while OAM is blocked and `$00` otherwise on the DMG
  ([Memory Map](https://gbdev.io/pandocs/Memory_Map.html)), in place of the `$FF` that `bus_spec.rb` expects since plan
  02; the Color's values are for plan 25
- [ ] The registers, LCD on and off, the first line after turning it on
- [ ] Deadlines and `Console#run_frame`

## Acceptance criteria

- [ ] Mooneye's `acceptance/ppu`: `vblank_stat_intr-GS`, `intr_1_2_timing-GS`, `intr_2_0_timing`, `stat_irq_blocking`,
  `stat_lyc_onoff`, `lcdon_timing-GS` and `lcdon_write_timing-GS` pass, or each has a recorded reason that names the
  plan that closes it.
- [ ] Mooneye's `di_timing-GS`, `halt_ime0_ei`, `halt_ime0_nointr_timing` and `halt_ime1_timing2-GS` pass. They wait for
  a VBlank, and so does Blargg's `halt_bug.gb`. The last one of Mooneye wants `HALT` and `NOP` to take the same time
  until a VBlank, while with the timer `HALT` takes one machine cycle more (plan 07, decision 6), so the dot in which
  the PPU requests its interrupts matters.
- [ ] `TestRoms::LineCounter`, which stands for LY since plan 06, goes away.
- [ ] A polling loop on LY triggers no drawing work, shown by a spec.
- [ ] `run_frame` always ends, with the LCD off too.

## Open decisions

1. Frame boundaries with the LCD off. Recommendation: as above, and the frame shown is blank.
2. Which source wins when Pan Docs and TCAGBD differ by some dots. Recommendation: the ROM decides, and the plan records
   it.

## References

[Rendering](https://gbdev.io/pandocs/Rendering.html), [STAT](https://gbdev.io/pandocs/STAT.html),
[LCDC](https://gbdev.io/pandocs/LCDC.html),
[Accessing video memory](https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapter 8,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='mooneye-test-suite/acceptance/ppu/stat_irq_blocking.gb'`. Expected:
   "The ROM passed."

## Jargon

- **VBlank**: the pause after the last line, when games prepare the next picture.
- **Rising edge**: the moment a signal goes from off to on.
