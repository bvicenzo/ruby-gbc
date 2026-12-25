# 28 — Double speed

**Status:** done (2026-12-25)
**Depends on:** [25](25-cgb-model-and-banks.md)
**Loop:** plan loop, correctness loop

## Goal

The CPU at twice its speed, with everything that follows it and everything that does not.

## In plain words

The Color can run its processor twice as fast. The screen and the sound do not speed up, so their relation to the
processor changes.

## Context

[SPD and the speed switch](https://gbdev.io/pandocs/CGB_Registers.html): the CPU, the timer, the serial port and OAM DMA
double; the PPU, VRAM DMA and sound do not; the switch stops the CPU for 2050 machine cycles and DIV does not tick
meanwhile. [DIV-APU](https://gbdev.io/pandocs/Audio_details.html) uses bit 5 of DIV instead of bit 4.

## Scope

In: the switch through `STOP`, both speeds in every component.
Out: VRAM DMA (plan 29).

## Design notes

- The bus changes one variable (architecture decision 6), `@dots_per_machine_cycle`, through a method that this plan
  adds. The timer's rates per dot double.
- `STOP` already reads its second byte and ignores it (plan 05, decision 1). Pan Docs has a
  [chart](https://gbdev.io/pandocs/Reducing_Power_Consumption.html) of everything else it may do, and AGE's
  `spsw-stop-prefetch-cgbBCE.gb` may judge the length.
- The OAM DMA of the Color waits here with its details (plan 25, decision 9). Gambatte's `oamdma` ROMs judge them, 204
  of 400 fail, and SameBoy (`GB_dma_run` and `is_addr_in_dma_use`) has rules to try:
  - a source from `$E000` on gives `$FF`, and 131 of those ROMs have one;
  - when the source is not work RAM, an access of the CPU to work RAM does get there, but the bit 12 of its address
    comes from the source;
  - a write in a conflict puts 0 in OAM, or nothing at all, by the source and the revision;
  - `oamdma_srcD000_wrambankchange_1` changes the bank of work RAM during the copy. Ours copies all the bytes at the
    start.
- `tc00_irq_late_retrigger_2` and `start_wait_trigger_int8_read_if_2` of Gambatte say that the Color discards a repeated
  request one machine cycle sooner than the DMG. A decision for this plan, which changes that moment anyway.
- `Cgb::Renderer` and `Cgb::StatInterrupt` say when a write counts, up to 5 dots *after* it (plan 26, decisions 3 and
  4). In double speed a machine cycle is only 2 dots, so the next access of the CPU can come before that. SameBoy has
  other numbers for this speed (`cgb_double_conflict_map`), and Gambatte's ROMs with `ds` or `lcdoffset` in their names
  judge them: 41 in `lcd_offset`, and some in nearly every folder.
- Pan Docs says that it is unknown whether interrupts can happen during the pause. A gap, unless a ROM decides.

## Tasks

- [x] The method of the bus that changes the dots per machine cycle
- [x] SPD and the switch
- [x] Timer, serial, OAM DMA and DIV-APU at both speeds
- [x] The video locks during the pause, as documented

## Acceptance criteria

- [x] Blargg's `interrupt_time` matches its CGB picture.
- [x] `cpu_instrs` and `mem_timing` pass on `Cgb`.
- [x] The cost of double speed per frame is measured.

## Decisions

They were taken with a prototype of the whole plan, run against the 1194 ROMs of Gambatte whose names have `ds`,
`speedchange` or `lcdoffset`, and against AGE's.

1. **What follows the CPU is told once, when the speed changes.** `Cgb::SpeedSwitch` is the register SPD, and does the
   change: it tells the bus, the OAM DMA, the system counter with those that watch it, and the parts of the PPU that say
   when an access counts. Each keeps its own numbers for the speed that it has, so nobody asks for the speed at an
   access. The original, and the Color in Non-CGB mode, have a `Cpu::NoSpeedSwitch`.
2. **The clock goes on in dots.** The system counter is still the clock seen from the last time that it was 0, but in
   double speed it goes up twice in each dot. The timer and the serial port count in values of that counter, so they
   double with no change. The sequencer of the sound watches the bit above the usual one, and so keeps its rate.
3. **The pause is a HALT of 32 768 machine cycles, and DIV counts in it.** Pan Docs disagrees with itself. The page of
   the registers says 2050 machine cycles, with DIV stopped. The [chart of
   `STOP`](https://gbdev.io/pandocs/Reducing_Power_Consumption.html) says that DIV goes back to 0, and that the CPU
   enters HALT, which ends by itself after about `$20000` T-cycles. SameBoy (`stop`, in `sm83_cpu.c`) and Gambatte
   (`Memory::stop`) do what the chart says, and the 43 ROMs of Gambatte that read DIV and TIMA after the pause pass only
   like that. DIV goes back to 0 after the second byte of `STOP` is read.
4. **An interrupt that is already pending means no pause**, and `STOP` has then only 1 byte. One that comes later ends
   the pause, as it ends a HALT. Both are in the chart. It also says that the CPU "glitches" if it takes interrupts and
   one is pending: ours changes the speed and answers it.
5. **The CPU and the PPU end up out of step by an odd number of dots**: 4 dots pass in a change to double speed, and 1 in
   the change back. No document says so; AGE's `spsw-mode0`, verified on real consoles, and Gambatte's `lcd_offset` do.
   So a game that went back to the normal speed looks at the PPU in dots that no game of the original sees, and the
   moments of `Cgb::FrameTiming` cannot be multiples of 4 any more.
6. **The moments of both speeds come from Gambatte's formulas** (`video.cpp` and `video.h`), turned into dots of our
   line, and were then moved one by one: any other value loses ROMs. They are tables, one for each speed.
7. **The OAM DMA of the Color is a class of its own**, with the rules of SameBoy and Gambatte that no document has. 372
   of the 400 ROMs of `oamdma` pass, and 196 did. Of the others, 24 read the addresses after OAM or `$FF01` as the CPU
   CGB C does, and our console gives there what Pan Docs says of the E.
8. **During the pause the PPU cannot reach what it had let go**, as Pan Docs says: the picture is black if the change
   came in mode 0 or 1, and has no objects if it came in mode 2. The registers of the Color for the palettes are written
   only by a CPU that runs, so it is enough to change the colours when the pause starts and when it ends.
9. **What is left goes to where it belongs.** The sound after a change of speed is a dot or two away in 24 ROMs, and
   waits for the sound of the Color, in plan 31. About 80 more, on writes in the very dots in which something starts,
   are known gaps, like those of plan 26. So is the request that the Color discards one machine cycle sooner
   (`tc00_irq_late_retrigger_2` and `start_wait_trigger_int8_read_if_2`): the change of speed did not explain it. ROMs
   that use the DMA to video RAM wait for plan 29.
10. **The timer after a change of speed is that of the CPU CGB C**, like the moments of the picture (decision 43 of the
    architecture): the judges are of that revision. AGE has a ROM of the same for the E, `spsw-tima-cgbE`, which fails.

## References

[CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) 3.7 and 3.8

## What was done

`Cgb::SpeedSwitch` is the register SPD, and `STOP` changes the speed through it. The clock still counts dots: at double
speed a machine cycle has 2, and the system counter, which the timer, the link cable and the sound watch, goes up twice
in each. The picture has a table of its moments for each speed. In the pause of the change the screen loses its colours
or its objects, as Pan Docs says, and the OAM DMA of the Color has its own conflicts. The scores of the
[test ROMs](../docs/test-roms.md) went up in every folder that changes the speed. A frame costs 1.96 ms at double speed
and 1.16 ms at the normal one, on the same computer. What is left is in the
[known gaps](../docs/architecture.md#known-gaps).

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='blargg/interrupt_time/interrupt_time.gb'`. Expected: "identical".

## Jargon

- **Double speed**: 2 dots per machine cycle instead of 4.
- **Pause**: the time in which the CPU is at rest while its speed changes. The picture and the sound go on.
- **Out of step**: the CPU looks at the PPU in dots that are not multiples of 4 from the start of a line.
- **Conflict**: an access of the CPU to a memory whose wires the OAM DMA is using. It never gets there.
