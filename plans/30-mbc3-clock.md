# 30 — MBC3 clock

**Status:** done (2026-12-25)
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

- [x] Counting, latching, halting and carrying
- [x] Writes, including below one second
- [x] The save file, compatible with what other emulators write
- [x] Runs with no window, which do not depend on the day

## Acceptance criteria

- [x] The three parts of rtc3test match their pictures, driven by an input script, on both consoles.
- [x] Two headless runs give the same digest on different days, with a save and without one.
- [x] A save written ten minutes ago opens with the clock ten minutes later.

## Decisions

1. **The clock is in the file as in BGB and VBA-M**: 48 bytes after the RAM, which are 10 numbers of 32 bits and one of
   64, the lowest byte first. They are the five registers, the five latched ones, and the seconds from 1970 to when the
   file was written ([the page of BGB](https://bgb.bircd.org/rtcsave.html), which describes it). We also read the older
   form, of 44 bytes, whose time has 32 bits, and we never write it, as that page asks. A file with the RAM alone is
   still good: its clock starts from 0, as in a new cartridge. SameBoy reads and writes the same form
   ([gb.c](https://github.com/LIJI32/SameBoy/blob/master/Core/gb.c)); see decision 3 for a time in the future.
2. **A time in the future does not move the clock**, as the page of BGB says. A clock that the game stopped does not
   move either.
3. **A run with no window never looks at the calendar.** With `--save`, no time passes while the game is closed, and the
   file gets `$7FFFFFFF7FFFFFFF` as its time, which is what the page of BGB gives to who does not know the time. Whoever
   opens it later finds a time in the future, and does not move the clock; SameBoy also turns on the mark that says
   that the days started again, so that the game asks for the time. So `run` needs no option for the time. The price:
   after a `run` on the save of a real game, nobody knows any more how long ago it was played, and the help says so.
4. **The file is written when the RAM changes, as before, or when the game sets the clock**, and not because time
   passed: the computer counts that too, and an old file gives the right time when it is opened again. So a window where
   nobody played does not write over a save that is newer than it, and a crash loses no time. There are two exceptions.
   A clock that no file had is written once, to say when it started; and a run with no window always writes at the end,
   because no calendar counted what it played.
5. **What a game writes reaches the clock, and not the latched copy.** Pan Docs says that the copy does not change until
   the next latch. SameBoy does the same.
6. **Only $00 and then $01 latch**, as Pan Docs says, and as [an older
   Gambatte](https://github.com/libretro/gambatte-libretro/blob/master/libgambatte/src/mem/rtc.h) does. SameBoy and [a
   newer Gambatte](https://github.com/pokemon-speedrunning/gambatte-core) latch at any write, and no test ROM tells
   which is right: rtc3test always writes both. A game that writes both sees no difference. It is a known gap.
7. **A register keeps only the bits that it has, and a value that no clock shows is kept and counted from**: 63 seconds
   become 0, and the minute does not change. rtc3test says so ([its
   tests](https://github.com/aaaaaa123456789/rtc3test/blob/master/tests.md), Range tests); Pan Docs says only which
   values are right.
8. **A write to the seconds starts the second again, and no other write does.** rtc3test measures it (Sub-second
   writes). A clock that stops keeps the part of the second that had passed.
9. **A cartridge with a clock and no RAM, type `$0F`, has a save too**: the 48 bytes alone.
10. **While the window is paused, or slower than the console, the clock is slow with it**, because it counts the time of
    the game. When the game sets the clock or saves, that time is lost for good. A real cartridge would not lose it. To
    recover it, the file could say how much the clock is behind; it is a known gap, for the user to decide. **After M8
    the user chose to do as the real cartridge.** In a window, `Saves::ClockRecord#catch_up` compares, after each frame
    and before the last save, the time of the computer with that of the game, and gives the clock what is missing. A
    difference under two seconds may be only the rounding, and stays. A run with no window does not do it, so it still
    gives the same on any day.

## References

[MBC3](https://gbdev.io/pandocs/MBC3.html), [rtc3test](https://github.com/aaaaaa123456789/rtc3test),
[the time in a save](https://bgb.bircd.org/rtcsave.html)

## What was done

- `Mappers::RealTimeClock` counts seconds, minutes, hours and days, with the odd values and the parts of a second that
  rtc3test measures. The three parts of that ROM match their pictures on both consoles.
- The save of a game with a clock has 48 bytes more, in the form that BGB, VBA-M and SameBoy share.
- A run with no window gives the same digests whatever the day.
- The independent review found that closing a window where nobody had played wrote over a newer save. Now the file is
  written only when the game changed something (decision 4).
- The clock was slow after a pause of the window. Since M8 it catches up (decision 10).

## Manual test

1. Run `bundle exec exe/ruby-gbc roms/<Pokémon Crystal>`, start a new game, and set the time when Professor Oak asks for
   it. Play until you can walk, save in the menu, and close the window.
2. Ten minutes later, run it again and continue. Expected: the day and the time at the bottom of the first menu are ten
   minutes ahead. Do not use `run --save` on this save meanwhile: it makes the clock lose time (decision 3).
3. In the game, pause with P for some minutes, go on, and save, close the window and
   continue. Expected: the first menu has the right time, with those minutes too.

## Jargon

- **Latch**: freezing a copy of a value to read it calmly.
- **Halt flag**: the bit with which a game stops the clock, to set it.
- **Carry of the days**: the bit that says that the days passed 511, the last that the cartridge can count, and started
  again from 0.
- **Digest**: a fingerprint of all the pictures or of all the sound of a run. Two runs with equal digests were equal.
