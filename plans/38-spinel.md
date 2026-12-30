# 38 — Spinel

**Status:** done (2026-12-29)
**Depends on:** [32](32-cgb-performance-pass.md)
**Loop:** performance loop

## Goal

Compile the core with Spinel, matz's ahead-of-time compiler, and compare its speed with the JITs.

## In plain words

Instead of compiling while the program runs, compile everything before. An experiment, not a product. "It does not
compile, and this is why" is a valid result.

## Context

- ruby-nes' core ran unchanged under Spinel, headless, up to 2.75 times as fast as YJIT with type hints
  ([inherited findings](../docs/inherited-findings.md)). That was Spinel 2026.10.25 and Ruby 4.0.9 on a Mac, so its
  method is reused here and its numbers are not. On 2026-12-28, with this plan already implemented, its plan 54 measured
  again on this computer, with the same Ruby and Spinel: 1.5 times as fast as ZJIT with type hints. The report compares
  with that ([Spinel](../docs/spinel.md#beside-ruby-nes)).
- On Ruby 4.1.0 ZJIT is faster than YJIT in the games ([plan 39](39-ruby-4-1.md)), so Spinel is compared with both.
- What this core has and ruby-nes' had not, and may get in the way:
  - `Console#restore` (plan 34) replaces ten parts of the console with what `Marshal.load` gives, whose types Spinel
    cannot know. If that reaches the hot paths, they become slow.
  - `Console` takes its model, `Dmg`, `Cgb` or `Cgb::NonCgbMode`, as a value, and reads constants through it. Spinel
    says that it compiles that, but it only knows which one it is when the program runs.
- `bench/frames.rb` requires files by a computed path and names `RubyVM`, and `bench/cpu.rb` loads `net/http`. All
  three were obstacles in ruby-nes, so the compiled programs have entry points of their own.

## Scope

In: the CPU and frame workloads, compiled; the digests; the type seeds; the report.
Out: the window, changes to the core that only Spinel needs, and Spinel in CI.

## Design notes

- This is why the core has no metaprogramming and no autoloader.
- `FrameBenchmark::Rounds` and `CpuBenchmark::Rounds` already measure in turns, and already fail when the digests, or
  the machine cycles, differ between configurations. Spinel is one more configuration for them.
- The entry points in `spinel/` are plain Ruby that CRuby runs too, which is how the specs cover them.

## Decisions

1. **Spinel is pinned to the release 2026.12.22.1**, checked by the SHA-256 that GitHub publishes, and built in
   `tmp/spinel/` with no `make install`. It can be reproduced, and changes nothing in the system.
2. **What only Spinel needs is in `spinel/`**, outside `lib/` and outside the gem.
3. **If the core does not compile without a change to `lib/`, the loop stops and the user decides**, with the error and
   the smallest change that solves it.
   The trial found two lines that Spinel refuses, and the user approved the change of both on 2026-12-27. With them the
   whole core compiles. The start of a `sum` moved out of it in `Apu#status`, and `Registers` calls `members` by the
   name of the class. Neither runs once per instruction, and the result is the same.
   On 2026-12-29, after the merge, the user asked for both to leave `lib/`, because Spinel changes every week. Now they
   are patches in `spinel/workarounds/`, for a copy of the code, used only while Spinel still has the defect.
4. **Three configurations are measured**: `spinel`, `spinel with types`, and that one with integers that wrap
   (`--int-overflow=wrap`). They tell the gain of each step.
5. **The type seeds are in `spinel/sig/gbc.rbs`**, never in comments in `lib/`. Spinel trusts them without checking
   ([RBS type seeds](https://github.com/matz/spinel/blob/2026.12.22.1/docs/rbs-extract.md)), so every version of them
   runs once in a build with `-DSP_RBS_CHECK`.
6. **The window stays out.** It is where ruby-nes stopped.
7. **Nothing of this runs in CI**: to build Spinel there would not protect the emulator.
8. **The JIT is not started by who calls**, as was planned: `Configuration.start_jit` leaves at once in a program that
   Spinel compiled. It is one line, and `Session` and `Workload#play` stay as they were.
9. **The seeds are of the instance variables only.** Those of the methods gave no gain of 3% and doubled the file. The
   ideas were first tried in one round. The review asked for more, and 5 rounds in turns said the same. Spinel may have
   given many of them up without a word, so this does not say that they are worth nothing
   ([Spinel](../docs/spinel.md#what-was-tried-before)). On 2026-12-29, after the merge, those of the methods that build
   a mapper joined them, with 14% in The King of Fighters '95.
10. **There is a fourth configuration, `spinel with checked types`**, measured only when asked for. It is the build with
    `-DSP_RBS_CHECK` of decision 5.
11. **Defects of Spinel become drafts in `docs/spinel.md`.** To file them is up to the user.

## Tasks

- [x] A throwaway trial: build Spinel and compile the core, headless
- [x] `rake spinel:fetch`
- [x] The CPU workload, compiled
- [x] The frame workload, compiled, with the digests compared
- [x] `rake bench:spinel`
- [x] The performance loop, on the type seeds alone
- [x] `docs/spinel.md`, the tables, and the other documents

## Acceptance criteria

- [x] `rake spinel:fetch` builds the pinned release from nothing.
- [x] Blargg's ROMs pass in the executable, in the same machine cycles as in CRuby, or what stops them is documented.
- [x] The digests of the pictures and of the sound of each game are CRuby's, or what stops them is documented.
      **Milestone M10.**
- [x] The table has CRuby with no JIT, YJIT and ZJIT, and the three configurations of Spinel, measured in turns.
- [x] `docs/spinel.md` has the version, how to repeat it, what compiled, each obstacle, the type seeds and a conclusion.
- [x] `lib/` did not change, or the user approved each change and `bench:compare` shows no loss with YJIT.

## References

[Spinel](https://github.com/matz/spinel), its
[limitations](https://github.com/matz/spinel/blob/2026.12.22.1/docs/limitations.md), ruby-nes' `docs/spinel.md` and
plan 26

## Manual test

1. Run `bundle exec rake spinel:fetch`. Expected: the last line has the version, 2026.12.22.1.
2. Run `bundle exec rake bench:spinel WORKLOADS=fairylake`. It takes about 8 minutes the first time, because
   it compiles six programs. Expected: a table of the CPU and one of the frames, each with the three lines of Spinel
   beside those of CRuby. In that of the frames all have the same digests.

## Jargon

- **Ahead of time**: compiled before running.
- **Type seed**: a note that tells the compiler which kind of value a place always holds, so that it does not check.
- **Digest**: the fingerprint of all the pictures, or of all the sound, of a run.

## What was done

- `rake spinel:fetch` builds Spinel 2026.12.22.1, and `rake bench:spinel` compiles the CPU and the games and measures
  them beside Ruby. What only Spinel needs is in `spinel/`, out of the gem.
- **The core compiles and plays the same**, after a change to two lines of `lib/` that the user approved, and that
  later moved out of it (decision 3). The six workloads have the digests of Ruby, and the 11 ROMs of Blargg pass in the
  same machine cycles.
- **It is not faster than the JITs.** Whole games run at 54% to 68% of the speed of YJIT, and at 81% to 97% with the
  type seeds. So the emulator keeps running on Ruby ([the report](../docs/spinel.md)).
- The independent review found no defect in the emulation. Its ten points were fixed, among them that a program was
  compiled in the middle of a measured round.
- 4159 examples pass, with the slow ones.
- Left open: why the type seeds are worth 1.2 to 1.7 times here and 3 times in ruby-nes, on the same computer, Ruby and
  Spinel. Later the same day part of the cause was found, and the games got to 91% to 103% of the speed of YJIT
  ([Spinel](../docs/spinel.md#where-the-types-are-lost)).
- Four defects of Spinel are drafted in the report, and none was filed.
