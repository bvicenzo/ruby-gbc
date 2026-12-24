# 06 — Interrupts, HALT and serial

**Status:** pending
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
  of `HALT`; Pan Docs does not mention them. Mooneye's `halt_ime1_timing2-GS` decides.
- `STOP` has 1 byte instead of 2 when an interrupt is pending as it starts
  ([Pan Docs' chart](https://gbdev.io/pandocs/Reducing_Power_Consumption.html); plan 05, decision 1).
- Mooneye's `ie_push` shows that a dispatch can change its mind while it pushes PC.
- Blargg's `cpu_instrs`, `instr_timing` and `mem_timing` print through the serial port; the newer ones write to `$A000`
  (status at `$A000`, signature `$DE $B0 $61`, text from `$A004`), as
  [their notes](https://github.com/retrio/gb-test-roms/blob/master/dmg_sound/readme.txt) say.
- The internal serial clock is 8192 Hz
  ([Serial Data Transfer](https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html)).

## Scope

In: `InterruptController`, the dispatch, `HALT` and its bug, the length of `STOP` with an interrupt pending, `Serial`,
`Console`, the runners of Blargg's and Mooneye's ROMs, the comparison with Gameboy Doctor's logs.
Out: the timer (plan 07), a real link cable (backlog).

## Design notes

- Components call `request(source)`. The controller keeps `pending`, IF & IE, up to date at each request and register
  write. The CPU reads one Integer per instruction, and does not ask each component
  ([inherited findings](../docs/inherited-findings.md)).
- A halted CPU advances the clock to the nearest deadline; until plan 10 the serial port is the only one that has any.
- Gameboy Doctor's logs were made with LY fixed at `$90`, so its runner plugs a device that answers so.
- The logs stay in their ZIP files, `gameboy-doctor/1.zip` to `11.zip`, because they take 1.86 GB unpacked (plan 00,
  decision 3). The comparison reads each one line by line as a stream, never whole.
- Mooneye and SameSuite end with `LD B, B` and pass when B, C, D, E, H and L hold 3, 5, 8, 13, 21 and 34.
- There is no LY before plan 10. If Mooneye's ROMs wait for a line before reporting, the runner plugs a device that
  counts lines from the clock, and the plan records it.
- A runner stops at a result or after a limit of emulated time, never by wall clock.

## Tasks

- [ ] `InterruptController`
- [ ] Dispatch in `Cpu#step`: priority, cycles, the `ie_push` case
- [ ] `HALT`: waking, IME off, the bug
- [ ] `STOP` with an interrupt pending, whose second byte runs as an instruction
- [ ] `Serial`: transfer with the internal clock, `$FF` received, the interrupt
- [ ] `Console`, which starts from `Dmg.registers_after_boot` (plan 05)
- [ ] Runners for serial, `$A000` and register reports; `rake test_roms:run ROM='<path>'`, with a variable
  because rake splits what is in brackets at the commas, and some ROMs have them in their names
- [ ] `rake 'cpu:doctor[number]'`, which stops at the first line that differs

## Acceptance criteria

- [ ] The 11 logs of Gameboy Doctor match, except where a log needs the timer (02), which plan 07 closes.
- [ ] The individual `cpu_instrs` ROMs pass, 02 again with plan 07.
- [ ] Mooneye: `boot_regs-dmgABC`, `ei_sequence`, `ei_timing`, `rapid_di_ei`, `halt_ime0_ei`, `if_ie_registers`,
  `ie_push`, or a recorded reason for each that waits.
- [ ] `docs/test-roms.md` has a result per ROM.

## Open decisions

1. Whether the runner prints serial text live. Recommendation: yes in the rake task, no in the specs.
2. How to run Blargg's CPU ROMs before plan 08. All of `cpu_instrs/individual`, `instr_timing` and `mem_timing` declare
   MBC1, though they have only 32 KiB, and `Mappers.build` refuses it. Recommendation: bring the smallest part of `Mbc1`
   forward, the choice of the ROM bank, instead of treating the cartridge as one with no mapper. The spec
   of `Debug::Tracer` does that since plan 05, and uses the right mapper from here on.

## References

[Interrupts](https://gbdev.io/pandocs/Interrupts.html),
[Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html), [halt](https://gbdev.io/pandocs/halt.html),
[Serial Data Transfer](https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapters 4 and 6,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[Gameboy Doctor](https://github.com/robert/gameboy-doctor)

## Manual test

1. Run `bundle exec rake 'cpu:doctor[6]'`. Expected: a line count and "all lines match".
2. Run `bundle exec rake test_roms:run ROM='blargg/cpu_instrs/individual/06-ld r,r.gb'`. Expected: the ROM's name and
   "Passed".

## Jargon

- **Pending**: requested and enabled, waiting for its turn.
- **IME**: the CPU's own "do not disturb" switch.
