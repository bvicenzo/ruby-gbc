# 10 — PPU registers and timing

**Status:** in progress (base d91e6b8)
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

## What happens in a line

The CPU looks at the PPU once in a machine cycle, so what matters is what each of its reads sees. This table is what
Mooneye's `lcdon_timing-GS` and `lcdon_write_timing-GS` expect, and it agrees with TCAGBD 8.8 to 8.11, but for
decision 6. "Dot" is that of the read, counted from the one in which LY changes.

| | Lines 1 to 143 | Line 0 | The first line after the LCD is turned on |
|---|---|---|---|
| Mode 2 in STAT | 4 to 80 | 4 to 80 | never: it says 0 |
| Mode 3 in STAT | 84 to 252 | 84 to 252 | 84 to 252 |
| LY = LYC is compared with | nothing at 0, LY from 4 | 0 | 0 |
| OAM cannot be read | 0 to 252 | 0 to 252 | 84 to 252 |
| OAM cannot be written | 4 to 76, and 84 to 252 | the same | 84 to 252 |
| VRAM cannot be read | 80 to 252 | 80 to 252 | 84 to 252 |
| VRAM cannot be written | 84 to 252 | 84 to 252 | 84 to 252 |

- Turning the LCD on is dot 4 of line 0: the first line is 4 dots shorter.
- Line 144 says mode 0 at dot 0 and mode 1 from 4 on. VBlank is requested at 4.
- Line 153 says LY 153 at dot 0, and 0 from 4 on. LYC is compared with 153 at 4, with nothing at 0 and 8, and with 0
  from 12 on.
- STAT's mode 2 interrupt comes at dot 0 in lines 1 to 143, at 4 in line 0, and also at 4 in line 144.

## Design notes

- Position is arithmetic: dots since the LCD was turned on give the line and the dot. Reading LY or STAT computes them
  and draws nothing (architecture decision 8).
- The STAT interrupt is one line, the OR of its enabled sources; a rising edge requests it.
- The PPU's deadline is the earliest of VBlank and the next rising edge of the STAT line under the current settings.
- Mode 3 lasts 172 dots here, behind a method that plan 14 replaces.
- `Ppu::VideoMemory` and `Ppu::ObjectMemory` take the place of `Bus::Unmapped`, which answers for `$8000-$9FFF` and
  `$FE00-$FEFF` since plan 02.
- The level of the STAT line is a function of the position and of the registers, so nothing has to be done at each dot:
  at each deadline the PPU looks whether the line has just gone up.
- `run_frame` returns at VBlank. With the LCD off there is none, so it returns after 70 224 dots. The PPU counts the
  frames that ended, and always has a deadline, so a CPU at rest gets there too.

## Tasks

- [x] `Ppu::FrameTiming`: line, dot and mode at a dot
- [x] `Ppu::StatInterrupt`: sources, blocking, the DMG's spurious request
- [x] VRAM and OAM with their locks
- [x] `$FEA0-$FEFF`: `$FF` while OAM is blocked and `$00` otherwise on the DMG
  ([Memory Map](https://gbdev.io/pandocs/Memory_Map.html)), in place of the `$FF` that `bus_spec.rb` expects since plan
  02; the Color's values are for plan 25
- [x] The registers, LCD on and off, the first line after turning it on
- [x] When a CPU at rest looks at the interrupts: 2 dots after the cycle starts, as SameBoy does on the DMG. The timer's
  requests come at the end of a machine cycle and the PPU's before its middle, which is why `HALT` and `NOP` take the
  same time until a VBlank and not until the timer (plan 07, decision 6)
- [x] Where in the frame the boot ROM leaves the PPU, measured by GBMicrotest's `poweron_*`
- [x] Deadlines and `Console#run_frame`

## Acceptance criteria

- [x] Mooneye's `acceptance/ppu`: `vblank_stat_intr-GS`, `intr_1_2_timing-GS`, `intr_2_0_timing`, `stat_irq_blocking`,
  `stat_lyc_onoff`, `lcdon_timing-GS` and `lcdon_write_timing-GS` pass, or each has a recorded reason that names the
  plan that closes it.
- [x] Mooneye's `di_timing-GS`, `halt_ime0_ei`, `halt_ime0_nointr_timing` and `halt_ime1_timing2-GS` pass. They wait for
  a VBlank, and so does Blargg's `halt_bug.gb`. The last one of Mooneye wants `HALT` and `NOP` to take the same time
  until a VBlank, while with the timer `HALT` takes one machine cycle more (plan 07, decision 6), so the dot in which
  the PPU requests its interrupts matters.
- [x] GBMicrotest's ROMs about LY, LYC, STAT, the locks and the interrupts pass, or have a recorded reason. The runner
  learns to read their answer, which they leave in high RAM.
- [x] `TestRoms::LineCounter`, which stands for LY since plan 06, goes away.
- [x] A polling loop on LY triggers no drawing work, shown by a spec.
- [x] `run_frame` always ends, with the LCD off too.

## Decisions

1. **With the LCD off a frame ends every 70 224 dots**, and it is blank. A frame in which the LCD is turned on again
   ends at the next VBlank, so it can be longer.
2. **When Pan Docs and TCAGBD differ by some dots, the ROM decides**, and it is recorded here.
3. **The position is kept in steps of a machine cycle**, since no read can see less in normal speed. What depends on a
   single dot, such as the length of mode 3 with a scroll, is for plan 14.
4. **The interrupts keep single dots**, because a CPU at rest looks in the middle of a machine cycle. Where SameBoy and
   the ROMs differ, the ROM won: line 153 is compared with LYC in the same dot as any other line (Gambatte's
   `lyc153_late_ff45_enable_3`), and the call of a handler discards the request 3 dots after its last access, not 2
   (`late_m0irq_retrigger_2`).
5. **With the LCD off, the wire of STAT keeps only its part of LYC**, with the bit retained (Gambatte's
   `lcdoff_lycirqen_1` to `_4`). If the LCD goes off in the 4 dots in which nothing is compared, the bit is 0 and the
   wire still holds the last comparison, as in SameBoy. No ROM that we know judges that case.
6. **Mode 2 requests its interrupt at line 144, and in no other line of VBlank.** TCAGBD 8.11.1 shows a request also in
   lines 145 to 153, in a section marked "TODO: Checking this right now". SameBoy does not have them, and with them
   Gambatte's `lycint152_m2irq_1` and `lyc0m2int_m2irq_1` fail.

## What was done

- The PPU without pixels: `FrameTiming`, `StatInterrupt`, `VideoMemory`, `ObjectMemory` and the registers, connected to
  the bus and to the console. `run_frame` ends at VBlank.
- **Position after the boot ROM:** line 153, dot 396. Of all the positions of that line, it is the only one that suits
  the 44 ROMs of GBMicrotest that measure it.
- **The older Mooneye of wilbertpol and Gambatte were judges too**, though the plan did not ask for them. Gambatte found
  four rules that no other suite did: what a write to STAT does in the dot in which a line starts, the wire while the
  LCD is off, the moment line 153 is compared with LYC, and the moment a request is discarded.
- **The runner** reads the answer of GBMicrotest, and the end of the older Mooneye. `RomFamily` runs the ROMs whose
  names start alike, for the suites with hundreds of small ones. `LineCounter` went away.
- **What does not pass** is in the results of [Test ROMs](../docs/test-roms.md), with the plan that closes each. Two
  ROMs of GBMicrotest cannot pass, and the reason is there.
- **Speed:** the CPU alone runs as fast as before under YJIT, within the noise, and 1% to 8% slower under ZJIT
  ([Benchmarks](../docs/benchmarks.md)).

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
