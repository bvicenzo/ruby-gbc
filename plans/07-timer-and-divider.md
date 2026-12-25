# 07 — Timer and divider

**Status:** done (2026-12-24)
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

In: the system counter with DIV, `Timer` with its deadline, the DMG's rule for writes to TAC, and the serial port
following the same counter.
Out: the CGB's rule for writes to TAC (plan 25), DIV during `STOP` (plan 15), the sound's use of DIV (plan 21), double
speed (plan 28).

## Design notes

- `SystemCounter` answers for DIV. It is the clock minus the dot of its last reset, plus what the boot ROM left. A write
  to DIV resets it, and tells the devices that `attach` gave it, because the reset can turn off a bit that they watch.
  The APU joins them in plan 21.
- `Timer` answers for TIMA, TMA and TAC. TIMA is brought up to date by counting the edges between two values of the
  counter, with one division each and no loop.
- The deadline is the dot of the next interrupt, recomputed on each write and overflow; a stopped timer answers a time
  that never comes.
- `Serial` watches the same counter instead of counting from the write to SC.

## Tasks

- [x] `SystemCounter`: DIV, its reset, and the value that the boot ROM leaves
- [x] `Timer`: edges, overflow, the delayed reload, writes during it
- [x] TAC and DIV writes that tick
- [x] The deadline, connected to the console's loop
- [x] `Serial` on the system counter

## Acceptance criteria

- [x] All 13 ROMs of Mooneye's `acceptance/timer` pass, and `div_timing`, `boot_div-dmgABCmgb` and
  `serial/boot_sclk_align-dmgABCmgb` from `acceptance`.
- [x] Blargg's `instr_timing` and `mem_timing` pass, and `cpu_instrs` 02.
- [x] Gameboy Doctor's log 02 matches. Since plan 06 it does up to line 152 007.
- [x] Mooneye's remaining CPU timing ROMs (`call_timing`, `push_timing`, `intr_timing` and so on) pass, or each has a
  recorded reason. `intr_timing`, `pop_timing` and `halt_ime1_timing` pass; 13 use an OAM DMA (plan 13), and 4 wait for
  a VBlank (plan 10). The table of [`docs/test-roms.md`](../docs/test-roms.md) names them.

## Decisions

1. **The system counter is a part of its own.** The timer, the serial port and later the sound watch its bits, so none
   of them owns it.
2. **The CGB's rule for writes to TAC waits for the CGB (plan 25).** The sources disagree about it. Pan Docs and TCAGBD
   5.5 say that disabling the timer never ticks it on the CGB; Mooneye's `rapid_toggle`, which needs that tick, is
   recorded as passing there too. There is no CGB to test yet, so a rule object now would have a single use.
   Settled there: the CGB has no rule of its own (plan 25, decision 5).
3. **DIV during `STOP` waits for the button that ends it (plan 15).** Nothing runs during `STOP`, so until a button
   wakes the console nobody can see whether DIV stopped.
4. **A write to TMA in the cycle of the reload also reaches TIMA.** Pan Docs says both things: "the old value is
   transferred" in its page on the registers, and the new one in the page on obscure behaviour. TCAGBD 5.6 and Mooneye's
   `tma_write_reloading`, verified on consoles, say the new one.
5. **The serial clock comes from the system counter.** TCAGBD 5.1 says that a write to DIV does not affect it.
   Gambatte's `serial/start_late_div_write_wait_read_if` ROMs, verified on a DMG and a CGB, say that it does, and so
   does SameBoy.
6. **When the CPU looks at the interrupts.** It does so at the end of the machine cycle that fetches the next
   instruction, and gives that instruction up. Until this plan we looked one machine cycle too late for what a device
   requests, which only the timer could show. A CPU at rest fetches nothing, so leaving `HALT` because of the timer
   takes one machine cycle more than a series of `NOP`s. That is the extra time of TCAGBD 4.9, which decision 4 of plan
   06 had put aside. Mooneye's `rapid_toggle`, Gambatte's `tima/tc00_late_tc01` and GBMicrotest's `int_timer_halt` and
   `int_timer_nops` agree.
7. **The end of an interrupt's call discards also a request that comes in that very machine cycle.** Gambatte's
   `tima/tc00_irq_late_retrigger_3` and `serial/start_wait_trigger_int8_read_if_3` judge it.

## What was done

- `SystemCounter` and `Timer`. `Serial` watches the counter instead of counting from the write to SC.
- `catch_up` of the timer and of the serial port accepts a dot, so that `Console#step` can ask for one machine cycle
  ahead (decision 6).
- The counter starts at `$ABC8`, right for `boot_div-dmgABCmgb`. TCAGBD gives `$ABCC`; we take it to count from one
  machine cycle later.
- Gambatte's 151 ROMs for the DMG about the timer, DIV and the serial port, and GBMicrotest's 58, were tried by hand,
  and all pass. Decisions 6 and 7 come from there.

## References

[Timer and Divider Registers](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html),
[Timer obscure behaviour](https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapter 5,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='blargg/mem_timing/individual/01-read_timing.gb'`. Expected: "Passed".
2. Run the same for `mooneye-test-suite/acceptance/timer/tima_reload.gb`. Expected: "the registers have the
   values of a success" and "The ROM passed."

## Jargon

- **Falling edge**: the moment a bit goes from 1 to 0.
- **Overflow**: a counter passing its maximum and starting again.
