# 03 — CPU: registers and loads

**Status:** done (2026-12-24)
**Depends on:** [02](02-bus-and-clock.md)
**Loop:** plan loop, correctness loop

## Goal

The SM83's registers, its fetch and dispatch, and every 8-bit and 16-bit load, judged by the sm83 cases.

## In plain words

We start the CPU with its simplest work: moving bytes between its registers and memory. The judge is a set of 1000
examples for each instruction, giving the state before, the state after, and what happened on each cycle.

## Context

- Registers A, F, B, C, D, E, H, L, SP and PC
  ([CPU Registers and Flags](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html)). F keeps only its upper 4 bits.
- Opcodes, lengths, cycles and flags as data: [gb-opcodes](https://gbdev.io/gb-opcodes/optables/). Each instruction in
  prose: [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7). Each one cycle by cycle:
  [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.2 and 7.3.
- The sm83 cases give the registers, the memory and one `[address, value, kind]` entry per machine cycle
  ([SingleStepTests/sm83](https://github.com/SingleStepTests/sm83)). They judge the clock model as well as the results.
- Those cases were translated from the SM83 core of the emulator Ares, and their author says that they are "probably not
  perfect". They were not recorded on a console, so the test ROMs of plans 06 to 08 confirm what they say.
- **The sources disagree on `LD (nn), SP`.** In [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.3, the simple
  timing figure writes the high byte first, while the pseudocode under it writes the low byte first. RGBDS puts the low
  byte at the lower address, and all 1000 cases write it first. We write the low byte first.
- Eleven opcodes have no instruction, and "hard-lock the CPU until the console is powered off"
  ([CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html)). The section of gb-ctr about them is empty.

## Scope

In: `Cpu`, `Cpu::Flags`, `Cpu::Dispatch`, `Cpu::Loads`, `PUSH` and `POP`, `NOP`, the undefined opcodes, the sm83 case
runner and its flat memory. That is 101 opcodes with an instruction, and the 11 undefined ones.
Out: arithmetic (plan 04), jumps, calls and interrupt instructions (plan 05), the registers' values after the boot ROM
(plan 06).

## Design notes

- Dispatch is a `case` on the high nibble whose branches are a `case` on the opcode, laid out as the opcode table
  ([inherited findings](../docs/inherited-findings.md)). Loads are regular, but an unrolled table is what the JIT likes
  and what a reader can compare with the reference.
- One Integer instance variable per 8-bit register and one boolean per flag, all set at construction, so no value
  changes class later.
- The sm83 cases assume a flat 64 KiB memory, so `FlatBus`, in `spec/support/`, takes the place of the bus. It has the
  bus's `read`, `write` and `idle`, and keeps a log of them (moved here from plan 02). It holds only the bytes of the
  case, because a wrong address already shows in the log.
- A cycle with no access still has an address and a value in the cases, as in `[49030, 3, "---"]`. `idle` knows neither,
  so only the kind of such a cycle is compared.
- The cases also have `ime` and `ie`, and `ei` for `EI`. They are not compared until plan 05.
- Each instruction makes its accesses in the documented order through the bus. `idle` covers cycles with no access, so
  no table of cycles is needed at run time.
- An opcode of plans 04 and 05 raises `Cpu::UnimplementedOpcode`, which says the opcode and its address. It must not
  lock the CPU up as an undefined one does, or a gap of ours would look like the hardware. Plan 05 removes the class.
- The fast suite runs the first 20 cases of each opcode, the slow one all 1000 (plan 00, decision 4). A spec declares
  the file it reads: `test_rom: 'sm83/00.json'`.

## Decisions

Settled with the user on 2026-12-23.

1. **A pair such as HL is two 8-bit variables**, combined only when it is used as an address. Most loads use one half,
   and the code reads as the opcode table does. Plan 09 measures the alternative.
2. **The opcode is fetched at the start of its own instruction**, not at the end of the previous one as the hardware
   does ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 6.1). The accesses fall on the same cycles, and the sm83
   cases are recorded this way. Interrupts are the exception, settled in plan 06.
3. **There is no `Cpu::Opcodes`**, the table of names, lengths and cycles that this plan had. Nothing would use it: the
   format of the tracer (plan 05) has no names, and the cases already check the length, through PC, and the cycles. The
   names of the instructions are in the specs.
4. **An undefined opcode locks the CPU up, and is not an error.** `locked?` and `locking_opcode` tell what happened.
   Each `step` of a locked CPU lets one machine cycle pass, so the picture and the sound go on. One of the test suites
   ends on purpose with `$ED`.

## Tasks

- [x] `Cpu::Registers`: the values of the registers at one moment, to start a CPU from and to compare
- [x] `Cpu::Flags`: composing and splitting F, whose low 4 bits are always 0
- [x] `FlatBus` in `spec/support/`: the bytes of a case, and a log of the machine cycles
- [x] `Sm83Cases` in `spec/support/`: load a file, run a case, compare registers, memory and accesses
- [x] Fetch, dispatch, the undefined opcodes and the ones without an implementation yet
- [x] 8-bit loads, 16-bit loads, `PUSH` and `POP`

## Acceptance criteria

- [x] All sm83 cases of the 101 opcodes pass: registers, memory and the machine cycle of each access.
- [x] `LD HL, SP+e` and `POP AF` have examples of their own for the flags.
- [x] Each of the 11 undefined opcodes locks the CPU up, which says which one it was and lets time pass.
- [x] Every opcode without an implementation is refused with one sentence.
- [x] No instruction of this plan allocates, on the real bus.
- [x] Branch coverage of the new files is complete.

## What was done

- `Cpu.new(bus:, registers:)` runs one instruction at each `step`: `NOP`, the 85 loads of 8 bits, the 7 of 16 bits, and
  the 8 of `PUSH` and `POP`. `Cpu::Dispatch` is the table and `Cpu::Loads` has what does not fit in one of its lines.
- `Cpu::Registers`, which the plan did not have, is a copy of all the registers. A CPU starts from one, the sm83 cases
  compare it, and plan 06 can write the state after the boot ROM with it.
- The 11 undefined opcodes lock the CPU up, and the 144 of plans 04 and 05 raise `Cpu::UnimplementedOpcode`. One example
  goes through all the 144, and its list shrinks as those plans implement them.
- `expect(Sm83Cases.sample(path)).to agree_with_the_cpu`, in `spec/support/`, runs the first 20 cases of an opcode, and
  `Sm83Cases.load` all 1000. A failure shows only the first difference.
- `Lint/DuplicateBranch` is off for the opcode table alone, where some instructions do the same as others.

## References

[CPU Registers and Flags](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html),
[CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html),
[gb-opcodes](https://gbdev.io/gb-opcodes/optables/), [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 5 to 7 and appendix A,
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83)

## Manual test

1. Run `SLOW=1 RUBYOPT=--yjit bundle exec rspec spec/ruby/gbc/cpu_spec.rb spec/ruby/gbc/cpu`. Expected: every opcode of
   this plan listed by its name, and green.

## Jargon

- **Opcode**: the byte that says which instruction to run.
- **Register pair**: two 8-bit registers used as one 16-bit number.
- **Stack**: a pile in memory. `PUSH` puts two bytes on top of it and `POP` takes them back.
- **Locked up**: the CPU stopped for good, until the console is turned off.
