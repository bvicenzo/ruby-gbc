# 03 — CPU: registers and loads

**Status:** pending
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

## Scope

In: `Cpu`, `Cpu::Flags`, `Cpu::Dispatch`, the loads, `PUSH` and `POP`, `NOP`, the opcode table, the sm83 case runner and
its flat memory.
Out: arithmetic (plan 04), jumps, calls and interrupt instructions (plan 05).

## Design notes

- Dispatch is a `case` on the high nibble whose branches are a `case` on the opcode, laid out as the opcode table
  ([inherited findings](../docs/inherited-findings.md)). Loads are regular, but an unrolled table is what the JIT likes
  and what a reader can compare with the reference.
- One Integer instance variable per 8-bit register and one boolean per flag, all set at construction, so no value
  changes class later.
- The sm83 cases assume a flat 64 KiB memory, so `FlatBus`, in `spec/support/`, takes the place of the bus. It has the
  bus's `read`, `write` and `idle`, and keeps a log of them (moved here from plan 02).
- A cycle with no access still has an address and a value in the cases, as in `[49030, 3, "---"]`. `idle` knows neither,
  so only the kind of such a cycle is compared.
- Each instruction makes its accesses in the documented order through the bus. `idle` covers cycles with no access, so
  no table of cycles is needed at run time.
- Undefined opcodes lock the CPU up ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.1). They stay locked, and
  the emulator says which opcode it was.
- `Cpu::Opcodes` (name, length, cycles) is for the tracer and the specs only.
- The fast suite runs the first 20 cases of each opcode, the slow one all 1000 (plan 00, decision 4). A spec declares
  the file it reads: `test_rom: 'sm83/00.json'`.

## Tasks

- [ ] `Cpu::Flags`: composing and splitting F, whose low 4 bits are always 0
- [ ] `FlatBus` in `spec/support/`: 64 KiB with no ranges, and a log of the machine cycles
- [ ] `Sm83Cases` in `spec/support/`: load a file, run a case, compare registers, memory and accesses
- [ ] Fetch, dispatch and the undefined opcodes
- [ ] 8-bit loads, 16-bit loads, `PUSH` and `POP`
- [ ] A spec comparing `Cpu::Opcodes` with the published JSON table

## Acceptance criteria

- [ ] All sm83 cases of the covered opcodes pass: registers, memory and the machine cycle of each access.
- [ ] `LD HL, SP+e` and `POP AF` have examples of their own for the flags.
- [ ] No allocation per instruction.

## Open decisions

1. Pairs such as HL: two 8-bit variables, or one 16-bit value. Recommendation: two 8-bit variables, compared with the
   alternative in plan 09.
2. Whether the opcode is fetched at the end of the previous instruction, as the hardware does
   ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 6.1), or at the start of its own. Recommendation: at the start,
   which gives the same access times; interrupts are the exception, settled in plan 06.

## References

[CPU Registers and Flags](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html),
[CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html),
[gb-opcodes](https://gbdev.io/gb-opcodes/optables/), [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 5 to 7,
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83)

## Manual test

1. Run `SLOW=1 RUBYOPT=--yjit bundle exec rspec spec/ruby/gbc/cpu`. Expected: every opcode of this plan listed and
   green.

## Jargon

- **Opcode**: the byte that says which instruction to run.
- **Register pair**: two 8-bit registers used as one 16-bit number.
