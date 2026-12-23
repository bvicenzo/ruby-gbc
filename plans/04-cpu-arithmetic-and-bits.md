# 04 — CPU: arithmetic and bits

**Status:** pending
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
- Traps to cover with examples of their own, each from [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7): `DAA`
  after additions and after subtractions; `ADD SP, e8` and its H and C from the low byte; `RLCA`, `RLA`, `RRCA` and
  `RRA`, which clear Z while their `$CB` counterparts set it; `INC` and `DEC`, which leave C alone; `ADD HL, r16`, which
  leaves Z alone.

## Scope

In: the instructions above.
Out: control flow (plan 05).

## Design notes

- One method per operation taking and returning a byte; the dispatch reads the operand and writes the result.
- `(HL)` operands read on one machine cycle and write on the next.
- Half-carry uses the inline idiom of the glossary.
- `BIT`, `RES` and `SET` take their mask from the dispatch as a constant, never by a shift of a varying amount.

## Tasks

- [ ] Addition, subtraction and comparison, with and without carry
- [ ] Logic, `INC`, `DEC`, `CPL`, `SCF`, `CCF`, `DAA`
- [ ] 16-bit arithmetic
- [ ] Rotates and shifts of A, then the `$CB` table

## Acceptance criteria

- [ ] All sm83 cases of the covered opcodes and of all 256 `$CB` opcodes pass.
- [ ] Each trap listed above has a named example.
- [ ] Branch coverage of the new files is complete.

## Open decisions

1. Whether the `$CB` table is a second two-level `case` or is decoded by fields. Recommendation: the `case`, measured
   against the other in plan 09.

## References

[gb-opcodes](https://gbdev.io/gb-opcodes/optables/), [RGBDS' gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) 7.4 to 7.6,
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83)

## Manual test

1. Run the CPU specs as in plan 03. Expected: the arithmetic and `$CB` groups listed and green.

## Jargon

- **Half-carry**: a carry between the lower and upper 4 bits of a byte.
- **DAA**: corrects a sum so that each half of the byte is a decimal digit; scores use it.
