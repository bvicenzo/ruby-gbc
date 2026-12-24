# 28 — Double speed

**Status:** pending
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
- Pan Docs says that it is unknown whether interrupts can happen during the pause. A gap, unless a ROM decides.

## Tasks

- [ ] The method of the bus that changes the dots per machine cycle
- [ ] SPD and the switch
- [ ] Timer, serial, OAM DMA and DIV-APU at both speeds
- [ ] The video locks during the pause, as documented

## Acceptance criteria

- [ ] Blargg's `interrupt_time` matches its CGB picture.
- [ ] `cpu_instrs` and `mem_timing` pass on `Cgb`.
- [ ] The cost of double speed per frame is measured.

## Open decisions

None yet.

## References

[CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) 3.7 and 3.8

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='blargg/interrupt_time/interrupt_time.gb'`. Expected: "identical".

## Jargon

- **Double speed**: 2 dots per machine cycle instead of 4.
