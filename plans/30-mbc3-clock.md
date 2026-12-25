# 30 — MBC3 clock

**Status:** in progress (base 252a9cb)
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

In: `Mappers::RealTimeClock`, its data in the save file, and what a run with no window does with that data.
Out: other cartridges with clocks (backlog).

## Design notes

- The clock advances with emulated time while the game runs, so runs are reproducible. The computer's clock is used only
  to load and to write a save, through an object given at construction.
- The clock counts the dots of the console, which do not change with the speed of the CPU. It is behind until somebody
  reads or writes it, so it costs nothing to a game that does not.

## Tasks

- [ ] Counting, latching, halting and carrying
- [ ] Writes, including below one second
- [ ] The save file, compatible with what other emulators write
- [ ] Runs with no window, which do not depend on the day

## Acceptance criteria

- [ ] The three parts of rtc3test match their pictures, driven by an input script, on both consoles.
- [ ] Two headless runs give the same digest on different days, with a save and without one.
- [ ] A save written ten minutes ago opens with the clock ten minutes later.

## Decisions

1. **The clock is in the file as in BGB and VBA-M**: 48 bytes after the RAM, which are 10 numbers of 32 bits and one of
   64, the lowest byte first. They are the five registers, the five latched ones, and the seconds from 1970 to when the
   file was written ([the page of BGB](https://bgb.bircd.org/rtcsave.html), which describes it). We also read the older
   form, of 44 bytes, whose time has 32 bits, and we never write it, as that page asks. A file with the RAM alone is
   still good: its clock starts from 0, as in a new cartridge. SameBoy reads and writes the same
   ([gb.c](https://github.com/LIJI32/SameBoy/blob/master/Core/gb.c)).
2. **A time in the future does not move the clock**, as the page of BGB says. A clock that the game stopped does not move
   either.
3. **A run with no window never looks at the calendar.** With `--save`, no time passes while the game is closed, and the
   file gets `$7FFFFFFF7FFFFFFF` as its time, which is what the page of BGB gives to who does not know the time. Whoever
   opens it later finds a time in the future, and does not move the clock. So `run` needs no option for the time.
4. **The file is written when the RAM changes, as before, and always at the end.** The clock changes every second, and
   writing for that would wear the disk for nothing. The time that a program lost in a crash is not lost: the next game
   counts from the time in the file.
5. **What a game writes reaches the clock, and not the latched copy.** Pan Docs says that the copy does not change until
   the next latch. SameBoy and Gambatte do the same.
6. **Only $00 and then $01 latch**, as Pan Docs says. SameBoy and Gambatte latch at any write, and no test ROM tells
   which is right: rtc3test always writes both. A game that writes both sees no difference. It is a known gap.
7. **A register keeps only the bits that it has, and a value that no clock shows is kept and counted from**: 63 seconds
   become 0, and the minute does not change. rtc3test says so ([its
   tests](https://github.com/aaaaaa123456789/rtc3test/blob/master/tests.md), Range tests); Pan Docs says only which
   values are right.
8. **A write to the seconds starts the second again, and no other write does.** rtc3test measures it (Sub-second writes).
   A clock that stops keeps the part of the second that had passed.
9. **A cartridge with a clock and no RAM, type `$0F`, has a save too**: the 48 bytes alone.

## References

[MBC3](https://gbdev.io/pandocs/MBC3.html), [rtc3test](https://github.com/aaaaaa123456789/rtc3test),
[the time in a save](https://bgb.bircd.org/rtcsave.html)

## Manual test

1. Open Pokémon Crystal, set the time, save and close. Open it ten minutes later. Expected: the clock moved ten minutes.

## Jargon

- **Latch**: freezing a copy of a value to read it calmly.
