# 07 — Timer and divider

**Status:** pending
**Depends on:** [06](06-interrupts-halt-and-serial.md)
**Loop:** plan loop, correctness loop

## Goal

The system counter behind DIV, and TIMA with its overflow, computed from the clock and exact to the machine cycle.

## In plain words

The console has a counter that never stops, and a timer that taps the CPU when it fills up. We do not count one by one:
we know what time it is, so we compute what the counter must show and when it will overflow.

## Context

- DIV, TIMA, TMA and TAC with their rates:
  [Timer and Divider Registers](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html).
- The traps: [Timer obscure behaviour](https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html). TIMA counts falling edges
  of one bit of the system counter, so writing DIV or TAC can add a tick; the reload comes one machine cycle after the
  overflow, and writes during those two cycles have special results.
- Disabling the timer can tick it on the DMG and not on the CGB: a difference between the models.

## Scope

In: `Timer`, its deadline, the DMG and CGB rules for writes to TAC.
Out: the sound's use of DIV (plan 21), double speed (plan 28), beyond leaving room for both.

## Design notes

- The system counter is the clock minus the dot of its last reset. TIMA is brought up to date by counting the edges
  between two dots, with one division, not a loop.
- The deadline is the dot of the next interrupt, recomputed on each write and overflow; a stopped timer answers a large
  Integer.
- The model's TAC rule is an object given at construction.
- `STOP` resets DIV, which only ticks again when the console wakes
  ([Timer](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html)); since plan 05 it does neither.

## Tasks

- [ ] The system counter and DIV
- [ ] TIMA: edges, overflow, the delayed reload, writes during it
- [ ] TAC and DIV writes that tick
- [ ] The deadline, connected to the console's loop

## Acceptance criteria

- [ ] All 13 ROMs of Mooneye's `acceptance/timer` pass, and `div_timing`, `boot_div-dmgABCmgb` and
  `serial/boot_sclk_align-dmgABCmgb` from `acceptance`.
- [ ] Blargg's `instr_timing` and `mem_timing` pass, and `cpu_instrs` 02.
- [ ] Gameboy Doctor's log 02 matches. Since plan 06 it does up to line 152 007.
- [ ] Mooneye's remaining CPU timing ROMs (`call_timing`, `push_timing`, `intr_timing` and so on) pass, or each has a
  recorded reason.

## Open decisions

None.

## References

[Timer and Divider Registers](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html),
[Timer obscure behaviour](https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapter 5,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='blargg/mem_timing/individual/01-read_timing.gb'`. Expected: "Passed".
2. Run the same for `mooneye-test-suite/acceptance/timer/tima_reload.gb`. Expected: "Passed".

## Jargon

- **Falling edge**: the moment a bit goes from 1 to 0.
- **Overflow**: a counter passing its maximum and starting again.
