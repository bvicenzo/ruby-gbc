# 04 — CPU: arithmetic and bits

**Status:** done (2026-12-24)
**Depends on:** [03](03-cpu-registers-and-loads.md)
**Loop:** plan loop, correctness loop

## Goal

Every 8-bit and 16-bit arithmetic and logic instruction, the rotates and shifts, and the whole `$CB` table.

## In plain words

Adding, subtracting, comparing and shuffling bits. The results are easy; the flags are the work. Flags are small notes
the CPU leaves about the last result, such as "it was zero" or "it overflowed", and games depend on every one.

## Context

- Flags Z, N, H and C ([CPU Registers and Flags](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html)).
- `$CB` opens a second table of 256 opcodes, regular in its operand and its operation
  ([gb-opcodes](https://gbdev.io/gb-opcodes/optables/)).
- `DAA` has a single source. Its section in [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.4, says "TODO", so we
  follow the algorithm of [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7), which gives the result of all 1000
  sm83 cases.
- Traps to cover with examples of their own, each from [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7):
  - `DAA` after additions and after subtractions.
  - `ADC` and `SBC`: the carry that comes in counts for H and C too.
  - `CP` leaves A alone.
  - `INC` and `DEC` of a byte leave C alone; those of a pair leave every flag alone.
  - `ADD HL, r16` leaves Z alone, and takes H from bit 11 and C from bit 15.
  - `ADD SP, e8` takes H and C from the low byte, and turns Z off.
  - `RLCA`, `RLA`, `RRCA` and `RRA` turn Z off, while their `$CB` counterparts turn it on when the result is zero.
  - `SWAP` turns C off, and `BIT` leaves it alone.

## Scope

In: the 109 instructions of arithmetic, logic and rotation in the main table, the prefix `$CB`, and the 256 opcodes of
its table.
Out: control flow, the 34 opcodes that are left (plan 05).

## Design notes

- One method per operation; the dispatch reads the operand. An operation that always writes to A, HL or SP does it
  itself, and the others return the result, which the dispatch writes.
- `Cpu::Arithmetic`, `Cpu::Logic`, `Cpu::Rotations` and `Cpu::SingleBits` hold the operations, and
  `Cpu::PrefixedDispatch` the `$CB` table.
- `ADD SP, e8` makes the same sum as `LD HL, SP+e8`, in 4 machine cycles instead of 3, so both use
  `adjusted_stack_pointer`, which moves from `Cpu::Loads` to `Cpu::Arithmetic`.
- `(HL)` operands read on one machine cycle and write on the next.
- Half-carry uses the inline idiom of the glossary.
- `BIT`, `RES` and `SET` take their mask from the dispatch as a constant, never by a shift of a varying amount.

## Decisions

Settled with the user on 2026-12-24.

1. **The `$CB` table is a second two-level `case`**, with a line per opcode, like the main table. It can be compared
   with the published one line by line, and it is the shape that YJIT ran best
   ([inherited findings](../docs/inherited-findings.md)). Plan 09 measures it against decoding by fields.
2. **The specs of `Cpu#step` are split by group of instructions**, because each opcode has a context of its own and one
   file would pass 3000 lines. `cpu_spec.rb` keeps the registers, the undefined opcodes and the loads;
   `cpu_arithmetic_spec.rb` has this plan's part of the main table, and `cpu_prefixed_opcodes_spec.rb` the `$CB` table.

## Tasks

- [x] Addition, subtraction and comparison, with and without carry
- [x] Logic, `INC`, `DEC`, `CPL`, `SCF`, `CCF`, `DAA`
- [x] 16-bit arithmetic
- [x] Rotates of A
- [x] The `$CB` table: rotates, shifts and `SWAP`, then `BIT`, `RES` and `SET`

## Acceptance criteria

- [x] All sm83 cases of the 109 opcodes and of the 256 `$CB` opcodes pass: registers, memory and machine cycles.
- [x] Each trap listed above has a named example.
- [x] The 34 opcodes of plan 05 are still refused with one sentence.
- [x] No instruction of this plan allocates, on the real bus.
- [x] Branch coverage of the new files is complete.

## What was done

- The 109 instructions of arithmetic, logic and rotation in the main table, and the 256 of the `$CB` table, which is
  `Cpu::PrefixedDispatch`. The operations are in `Cpu::Arithmetic`, `Cpu::Logic`, `Cpu::Rotations` and
  `Cpu::SingleBits`.
- The 34 opcodes of plan 05 still raise `Cpu::UnimplementedOpcode`.
- Every row of the main table has an instruction now, so its outer `case` ends in the row `$F` and has no `else` that
  refuses.
- `Bits` has a constant for each bit of a byte, `BIT_0` to `BIT_7`.
- `RomImage.with_program`, in `spec/support/`, which the plan did not have, builds a cartridge with a small program. The
  examples that check that no instruction allocates use it.

## References

[gb-opcodes](https://gbdev.io/gb-opcodes/optables/), [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) 7.4 to 7.6,
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83)

## Manual test

1. Run `SLOW=1 RUBYOPT=--yjit bundle exec rspec spec/ruby/gbc/cpu_arithmetic_spec.rb
   spec/ruby/gbc/cpu_prefixed_opcodes_spec.rb`. Expected: every opcode of this plan listed by its name, and green.

## Jargon

- **Half-carry**: a carry between the lower and upper 4 bits of a byte.
- **DAA**: corrects a sum so that each half of the byte is a decimal digit; scores use it.
- **BCD**, binary-coded decimal: a byte that holds two decimal digits, one in each half; `$42` stands for 42.
- **Rotate and shift**: move every bit one place to a side. The bit that falls out goes to the carry flag. A circular
  rotate also brings it back in at the other end, a plain rotate brings in the old carry, and a shift does neither.
- **Prefix**: a byte, `$CB`, that says that the next one is an opcode of a second table.
