# 09 — CPU benchmark

**Status:** in progress (base fbce5e3)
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
Out: whole frames (plan 19), changes to the core beyond what a variant proves, a rake task for profiles (plan 19).

"The CPU alone" is the console as it is: the CPU, the bus, the cartridge, the timer and the serial port, with no picture
and no sound.

## Design notes

- Workload: the individual ROMs of `cpu_instrs`. A process first runs all 11 once, to check that the CPU is right and to
  warm the JIT up. Then it measures several passes over the first 8, which are short and have much the same mix of
  instructions. Each ROM runs until it says "Passed", so a broken variant aborts instead of being measured.
- A pass takes the same number of machine cycles whatever the code, so a variant that changes it is broken too.
- Each configuration and variant runs in a process of its own. A variant reopens a class only there.
- Every table says the Ruby version, the CPU model, the power profile and the load of the machine.
- Rounds visit the baseline and every variant in turn, and every second round goes the other way, so that a machine that
  gets slower with time does not favour anyone. A variant is compared with the baseline of its own round.
- Limit of the workload: less than 3% of its instructions have the prefix `$CB`, so a change in how those are decoded
  shows little.

A first profile under YJIT said that every call is already compiled inline or as a direct jump, with no exits to the
interpreter. What is left is how many calls and reads an instruction makes, about 15 calls. It added the last two
variants.

| Variant | Question |
|---|---|
| `clock_in_cpu`: the clock in the CPU instead of the bus | what the exact clock costs, and where it is cheapest |
| `register_pairs`: pairs as one 16-bit value | architecture decision and plan 03, open decision 1 |
| `prefixed_by_fields`: `$CB` decoded by fields | plan 04, decision 1 |
| `bits_helpers`: `Bits` helpers on per-instruction paths | whether readable helpers are affordable, one of the findings to settle here |
| `interrupt_check_in_console`: the check inlined, made before the CPU is called | what the check costs per instruction |
| `devices_by_deadline`: the devices are only called when the nearest deadline comes | what it costs to ask them after each instruction |
| `flat_work_ram`: work RAM with no table of windows | what the table costs, which only the Color needs |

## Tasks

- [ ] The workload, the measurement and the report, test-first
- [ ] The rake tasks and the results file
- [ ] The variants, one at a time, each with a verdict
- [ ] `docs/inherited-findings.md` updated with what was confirmed or overturned

## Acceptance criteria

- [ ] Two runs of `rake bench:cpu` agree within 5%.
- [ ] Each variant has a recorded result, discarded ones included.
- [ ] A kept variant is rebuilt test-first, with all the ROMs still passing.

## Decisions

1. **A variant is kept by the rule of the performance loop**: at least 3% under YJIT, with the same results. If it also
   makes the code harder to read, or changes the architecture, it is only recorded here with a recommendation, and the
   user decides.
2. **The tasks print the table**, and append it to `docs/benchmarks.md` only when asked with `RECORD='<title>'`, so that
   trying the benchmark does not change a file.

## References

[inherited findings](../docs/inherited-findings.md), ruby-nes' `docs/benchmarks.md`

## Manual test

1. Close other programs and run `bundle exec rake bench:cpu`. Expected: a table with the three configurations and the
   percentage of real time, YJIT ahead.

## Jargon

- **Variant**: the same code written another way, only to compare speeds.
- **JIT**: a compiler that works while the program runs.
