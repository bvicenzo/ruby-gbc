# 30 — MBC3 clock

**Status:** pending
**Depends on:** [20](20-battery-saves.md)
**Loop:** plan loop, correctness loop

## Goal

The cartridge's real-time clock, kept between sessions, and still reproducible in tests.

## In plain words

Pokémon Crystal knows whether it is day or night because its cartridge has a clock with a battery. We keep the time in
the save file and work out how much passed while the game was closed.

## Context

[MBC3](https://gbdev.io/pandocs/MBC3.html): the registers, the latch, the halt flag, the 9-bit day counter and its
carry.

## Scope

In: `Mappers::RealTimeClock`, its data in the save file, the headless options.
Out: other cartridges with clocks (backlog).

## Design notes

- The clock advances with emulated time while the game runs, so runs are reproducible. The computer's clock is used only
  when a save is loaded, through an object given at construction.
- Headless runs start at a fixed time.

## Tasks

- [ ] Counting, latching, halting and carrying
- [ ] Writes, including below one second
- [ ] The save file, compatible with what other emulators write

## Acceptance criteria

- [ ] The three parts of rtc3test match their pictures, driven by an input script.
- [ ] Two headless runs give the same digest on different days.

## Open decisions

1. The format of the clock's data in the file. Recommendation: the one most emulators share, once a reference for it is
   found and cited.

## References

[MBC3](https://gbdev.io/pandocs/MBC3.html), [rtc3test](https://github.com/aaaaaa123456789/rtc3test)

## Manual test

1. Open Pokémon Crystal, set the time, save and close. Open it ten minutes later. Expected: the clock moved ten minutes.

## Jargon

- **Latch**: freezing a copy of a value to read it calmly.
