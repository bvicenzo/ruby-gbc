# 09 — CPU benchmark

**Status:** pending
**Depends on:** [08](08-mbc1.md)
**Loop:** performance loop

## Goal

A reproducible measure of the CPU alone without a JIT, under YJIT and under ZJIT, and the first decisions it settles.

## In plain words

Now that the CPU is right, we ask how fast it is. This gives us a starting number and lets us compare, once and for all,
a few ways of writing the same thing.

## Context

- ruby-nes measured its CPU this way in its plan 10. [inherited findings](../docs/inherited-findings.md) lists what is
  not tested again: the dispatch, the memory container and the flags.
- What must be measured here because the Game Boy differs: the clock advancing at each access, and the register pairs.
- Real time is 1 048 576 machine cycles a second in normal speed, twice that in double speed
  ([Rendering](https://gbdev.io/pandocs/Rendering.html)).

## Scope

In: `bench/cpu.rb`, the variants, `rake bench:cpu` and `rake bench:variants`, `docs/benchmarks.md`.
Out: whole frames (plan 19), changes to the core beyond what a variant proves.

## Design notes

- Workload: `cpu_instrs` individual ROMs run to the end, checked for "Passed", so a broken variant aborts instead of
  being measured.
- Each configuration and variant runs in a process of its own. A variant reopens a class only there.
- Every run records the Ruby version, the CPU model, the power profile and the load. Check first that
  `ruby --zjit -e 'p RubyVM::ZJIT.enabled?'` prints `true`.
- Rounds alternate, the baseline beside each variant.

| Variant | Question |
|---|---|
| clock in the CPU instead of the bus | what the exact clock costs, and where it is cheapest |
| pairs as one 16-bit value | architecture decision and plan 03, open decision 1 |
| `$CB` decoded by fields | plan 04, open decision 1 |
| `Bits` helpers on per-instruction paths | whether readable helpers are affordable, one of the findings to settle here |
| interrupt check inlined | what the check costs per instruction |

## Tasks

- [ ] The workload, the measurement and the report, test-first
- [ ] The rake tasks and the results file
- [ ] The variants, one at a time, each with a verdict
- [ ] `docs/inherited-findings.md` updated with what was confirmed or overturned

## Acceptance criteria

- [ ] Two runs of `rake bench:cpu` agree within 5%.
- [ ] Each variant has a recorded result, discarded ones included.
- [ ] A kept variant is rebuilt test-first, with all the ROMs still passing.

## Open decisions

1. Which variants to keep: the user decides any that trades readability for speed.

## References

[inherited findings](../docs/inherited-findings.md), ruby-nes' `docs/benchmarks.md`

## Manual test

1. Close other programs and run `bundle exec rake bench:cpu`. Expected: a table with the three configurations and the
   percentage of real time, YJIT ahead.

## Jargon

- **Variant**: the same code written another way, only to compare speeds.
- **JIT**: a compiler that works while the program runs.
