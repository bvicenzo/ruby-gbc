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
  instructions, but for the first (see the limit below). Before all that, one pass runs interpreted, and only then does
  the JIT start (decision 3). Each ROM runs until it says "Passed", so a broken variant aborts instead of being
  measured.
- A pass takes the same number of machine cycles whatever the code, so a variant that changes it is broken too.
- Each configuration and variant runs in a process of its own. A variant reopens a class only there.
- Every table says the Ruby version, the CPU model, the power profile and the load of the machine.
- Rounds visit the baseline and every variant in turn, and every second round goes the other way, so that a machine that
  gets slower with time does not favour anyone. A variant is compared with the baseline of its own round.
- Limit of the workload: 3.7% of the measured instructions have the prefix `$CB`, 15.5% in the ROM 01 and under 3% in
  each of the others, so a change in how those are decoded shows little.

A first profile under YJIT said that what is left is how many calls and reads an instruction makes, about 15 calls. It
added the variants from `devices_by_deadline` on. It also said that nothing ran in the interpreter, and that was wrong:
decision 3.

| Variant | Question |
|---|---|
| `clock_in_cpu`: the clock in the CPU instead of the bus | what the exact clock costs, and where it is cheapest |
| `register_pairs`: pairs as one 16-bit value | architecture decision and plan 03, open decision 1 |
| `prefixed_by_fields`: `$CB` decoded by fields | plan 04, decision 1 |
| `bits_helpers`: `Bits` helpers on per-instruction paths | whether readable helpers are affordable, one of the findings to settle here |
| `rare_states_in_one_flag`: one question for "at rest", "EI pending" and "HALT failed" | what the checks before each instruction cost |
| `devices_by_deadline`: the devices are only called when the nearest deadline comes | what it costs to ask them after each instruction |
| `flat_work_ram`: work RAM with no table of windows | what the table costs, which only the Color needs |
| `window_distances`: the tables hold distances to the address, not starts | whether the table can stay and cost less |

## Tasks

- [x] The workload, the measurement and the report, test-first
- [x] The rake tasks and the results file
- [x] The variants, one at a time, each with a verdict
- [x] `docs/inherited-findings.md` updated with what was confirmed or overturned

## Acceptance criteria

- [x] Two runs of `rake bench:cpu` agree within 5%.
- [x] Each variant has a recorded result, discarded ones included.
- [x] A kept variant is rebuilt test-first, with all the ROMs still passing.

## Decisions

1. **A variant is kept by the rule of the performance loop**: at least 3% under YJIT, with the same results. If it also
   makes the code harder to read, or changes the architecture, it is only recorded here with a recommendation, and the
   user decides.
2. **The tasks print the table**, and append it to `docs/benchmarks.md` only when asked with `RECORD='<title>'`, so that
   trying the benchmark does not change a file.
3. **The JIT starts after an interpreted pass.** With YJIT on from the start, the read of work RAM stayed interpreted
   for good, which hid more than two thirds of the speed and made variants look 40% better than they are
   ([benchmarks](../docs/benchmarks.md#the-jit-starts-late)). Plan 16 does the same for whoever plays.
4. **`devices_by_deadline` was kept**, +14% under YJIT. The clock model already described it, so it changes no
   architecture. It is the code now, and no longer a variant.
5. **For the user to decide, with a recommendation**: `window_distances` (+5% to +7%) and `flat_work_ram` (+10% to
   +11%), two ways of making the same read cheaper. Recommendation: in plan 24, with whole frames measured. The first
   costs a little clarity, and the second a bus for each model. `register_pairs` and `rare_states_in_one_flag` are at
   the limit of 3%, and make the code harder to read: recommended against.

6. **The variant "interrupt check inlined" became `rare_states_in_one_flag`.** The check is already two reads inline in
   `Cpu#step`, so there was nothing left to inline. The three questions asked beside it could be joined, and that is
   what was measured. The cost of the check alone stays unknown, and plan 19 has it.

## What was done

- `bench/cpu.rb` and `rake bench:cpu` measure the CPU alone; `rake bench:variants` compares it with seven variants.
- The CPU alone runs at about 30 times real time with YJIT, 9 with ZJIT and 4 with no JIT. **Milestone M2.**
- The devices are only called when the nearest of their deadlines comes.
- `docs/benchmarks.md` has every table, and the verdict on each variant.

## References

[inherited findings](../docs/inherited-findings.md), ruby-nes' `docs/benchmarks.md`

## Manual test

1. Close other programs and run `bundle exec rake bench:cpu`. Expected: a table with the three configurations and the
   percentage of real time, YJIT ahead at about 3000% on the machine of [benchmarks](../docs/benchmarks.md).

## Jargon

- **Variant**: the same code written another way, only to compare speeds.
- **JIT**: a compiler that works while the program runs.
- **Interpreter**: the part of Ruby that runs a program step by step, with no machine code.
- **Deadline**: the time of the next thing that a device has to do.
