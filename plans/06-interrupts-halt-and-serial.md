# 06 — Interrupts, HALT and serial

**Status:** in progress (base 57de46e)
**Depends on:** [05](05-cpu-control-flow.md)
**Loop:** plan loop, correctness loop

## Goal

Requests and dispatch of interrupts, waking from `HALT`, the `HALT` bug, and a serial port with nothing connected, so
that Blargg's programs can print their results.

## In plain words

An interrupt is a tap on the CPU's shoulder: it stops, runs a small routine, and goes back. We also connect the port of
the link cable, with no one on the other side, because the test programs write their results to it as text.

## Context

- IF, IE, IME, the priorities and the 5 machine cycles of a dispatch:
  [Interrupts](https://gbdev.io/pandocs/Interrupts.html). The five sources:
  [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html).
- `HALT` wakes when IE & IF is not zero, even with IME off; with IME off and one already pending, the byte after `HALT`
  is read twice: [halt](https://gbdev.io/pandocs/halt.html).
- [TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf), 4.9, adds 4 clocks to a dispatch out
  of `HALT`; Pan Docs does not mention them (decision 4).
- `STOP` has 1 byte instead of 2 when an interrupt is pending as it starts
  ([Pan Docs' chart](https://gbdev.io/pandocs/Reducing_Power_Consumption.html); plan 05, decision 1).
- Mooneye's `ie_push` shows that a dispatch can change its mind while it pushes PC (decision 3).
- `HALT` right after `EI`, with an interrupt pending, returns to the `HALT` itself
  ([halt](https://gbdev.io/pandocs/halt.html), from SameSuite's `ei_delay_halt`).
- After boot, IF is `$E1`: a VBlank is already requested
  ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers)).
- Blargg's `cpu_instrs`, `instr_timing` and `mem_timing` print through the serial port; the newer ones write to `$A000`
  (status at `$A000`, signature `$DE $B0 $61`, text from `$A004`), as
  [their notes](https://github.com/retrio/gb-test-roms/blob/master/dmg_sound/readme.txt) say.
- The internal serial clock is 8192 Hz
  ([Serial Data Transfer](https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html)).

## Scope

In: `InterruptController`, the dispatch, `HALT` and its bug, the length of `STOP` with an interrupt pending, `Serial`,
the smallest part of `Mbc1`, `Console`, the runners of Blargg's and Mooneye's ROMs, the comparison with Gameboy Doctor's
logs.
Out: the timer (plan 07), the rest of MBC1 (plan 08), a real link cable (backlog).

## Design notes

- Components call `request(source)`. The controller keeps `pending`, IF & IE, up to date at each request and register
  write. The CPU reads one Integer per instruction, and does not ask each component
  ([inherited findings](../docs/inherited-findings.md)).
- A program can read IF in the middle of an instruction, so the controller lets the devices catch up before it answers.
- In a whole frame, a halted CPU advances the clock to the nearest deadline; in this plan only the serial port has any.
- Gameboy Doctor's logs were made with LY fixed at `$90`, so its runner plugs a device that answers so.
- The logs stay in their ZIP files, `gameboy-doctor/1.zip` to `11.zip`, because they take 1.86 GB unpacked (plan 00,
  decision 3). The comparison reads each one line by line as a stream, never whole.
- Mooneye and SameSuite end with `LD B, B` and pass when B, C, D, E, H and L hold 3, 5, 8, 13, 21 and 34.
- There is no LY before plan 10. If Mooneye's ROMs wait for a line before reporting, the runner plugs a device that
  counts lines from the clock, and the plan records it.
- A runner stops at a result or after a limit of emulated time, never by wall clock.

## Tasks

- [x] `InterruptController`
- [x] Dispatch in `Cpu#step`: priority, cycles, the `ie_push` case
- [x] `HALT`: waking, IME off, the bug
- [x] `STOP` with an interrupt pending, whose second byte runs as an instruction
- [x] `Serial`: transfer with the internal clock, `$FF` received, the interrupt
- [x] `Mbc1`: the ROM bank, and one bank of RAM
- [x] `Console`, which starts from `Dmg.registers_after_boot` (plan 05)
- [x] Runners for serial, `$A000` and register reports; `rake test_roms:run ROM='<path>'`, with a variable
  because rake splits what is in brackets at the commas, and some ROMs have them in their names
- [x] `rake 'cpu:doctor[number]'`, which stops at the first line that differs

## Acceptance criteria

- [x] The logs of Gameboy Doctor match whole, except 02, which needs the timer and which plan 07 closes.
- [x] The individual `cpu_instrs` ROMs pass, 02 again with plan 07.
- [x] Mooneye: `boot_regs-dmgABC`, `ei_sequence`, `ei_timing`, `rapid_di_ei`, `if_ie_registers` and `ie_push` pass.
  `halt_ime0_ei` waits for plan 10, because it needs a VBlank.
- [x] `docs/test-roms.md` has a result per ROM.

## Decisions

The user approved the recommendations of plans 05 to 18 in advance, on 2026-12-24.

1. **The runner prints the serial text live in the rake task, and not in the specs.**
2. **The smallest part of `Mbc1` comes forward from plan 08**: the choice of the ROM bank, and one bank of RAM with its
   lock. All of Blargg's CPU ROMs declare that mapper, and his newer ones write their result to its RAM. Taking the
   cartridge for one with no mapper would test something that does not exist.
3. **A dispatch takes 5 machine cycles, and pushes PC on the fourth and on the fifth.** The sources disagree. Pan Docs
   lists two waits, the two pushes and the jump, and says "presumably". The
   [notes](https://gist.github.com/SonoSooS/c0055300670d678b5ae8433e20bea595#user-content-isr-and-nmi) that it links for
   the 5 cycles, and [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c), put the pushes at the
   end. We choose the interrupt between the two pushes, with IE and IF as they are then. `ie_push` checks that the first
   push can still change IE, and the second cannot. If nothing is left, the CPU goes to `$0000`. For a second push that
   writes to IF there is only SameBoy, which also uses the value from before it. SameBoy still counts an interrupt that
   a device requests during the second push, and we do not: the notes say that it counts until that push is reached.
4. **Leaving `HALT` takes no extra time.** TCAGBD says 4 clocks, on every model. Mooneye's `halt_ime1_timing2-GS`, whose
   source says that it was verified on the DMG, expects the same time as waiting with `NOP`s. It needs a VBlank, so it
   runs in plan 10.

## What was done

- `InterruptController`, `Serial`, `Mappers::Mbc1` with one register, and `Console`. The CPU answers interrupts, and
  `HALT` has its defect.
- `Bus#idle_until`, `Cpu#program_counter` and `Cpu::Loads#push_byte`, which the plan did not have.
- `Debug::Stepper`, which the plan did not have, tells the trace and the comparison what the next step will do, and gives
  up on a CPU that nothing wakes up in a second.
- `TestRoms::RomRun` and `TestRoms::LogComparison`, with the tasks `test_roms:run` and `cpu:doctor`.
- The logs come from an emulator that differs from the hardware in what IF reads. The console follows the hardware, and
  only the comparison follows the log ([results](../docs/test-roms.md#results)).
- `reti_intr_timing`, `bits/reg_f`, `bits/unused_hwio-GS` and `instr/daa` of Mooneye pass too. `halt_bug.gb` of Blargg
  waits for a VBlank, in plan 10.

## References

[Interrupts](https://gbdev.io/pandocs/Interrupts.html),
[Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html), [halt](https://gbdev.io/pandocs/halt.html),
[Serial Data Transfer](https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapters 4 and 6,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[Gameboy Doctor](https://github.com/robert/gameboy-doctor)

## Manual test

1. Run `RUBYOPT=--yjit bundle exec rake 'cpu:doctor[6]'`. Expected: "241011 lines match" and "All lines match".
2. Run `bundle exec rake test_roms:run ROM='blargg/cpu_instrs/individual/06-ld r,r.gb'`. Expected: the ROM's name,
   "Passed", and "The ROM passed."

## Jargon

- **Pending**: requested and enabled, waiting for its turn.
- **IME**: the CPU's own "do not disturb" switch.
