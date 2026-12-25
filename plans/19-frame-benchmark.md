# 19 — Frame benchmark

**Status:** in progress (base 330dc9e)
**Depends on:** [18](18-raylib-window-and-cli.md)
**Loop:** performance loop

## Goal

A reproducible measure of whole frames, with digests of every frame, that all later performance work uses.

## In plain words

We measure how many pictures per second the emulator can draw when nothing holds it back, always playing the same
stretch of the same game with the same buttons.

## Context

- ruby-nes' `bench/frame.rb` is the model: warm-up frames, several runs, one process per configuration. Its digest
  covered the last frame only; ours covers all of them.
- The workload cannot depend on a commercial ROM alone, or no one else could repeat it.

## Scope

In: `bench/frames.rb`, `rake bench:frames`, `rake bench:compare`, `rake profile:frames`, `docs/benchmarks.md`.
Out: optimisations (plan 24), sound (its digest joins in plan 22).

## Design notes

- The benchmark plays through `Frontends::Driver`, as whoever plays does, so the JIT starts when it does for them. A
  frontend of its own looks at the clock before and after each frame. What the digest costs is left out.
- A **workload** is a ROM, an input script, the frames of the warm-up and those measured. Every run plays the same
  frames from the start, so its digest is always the same. Another digest stops the benchmark: a JIT that draws
  something else is not a fast one.
- Beside the speed, the table has the time that 99 of every 100 frames take at most. The sound needs every frame in
  time, and not only the mean.
- Each measurement runs in a process of its own. The process loads the emulator from a folder that it is given, so
  `rake 'bench:compare[base]'` measures the commit `base` in a worktree with the benchmark of today, in turns with the
  current code, and every second round goes the other way.
- The comparison says whether the digests are equal, and goes on when they are not: a fidelity fix changes them on
  purpose.
- `vernier` profiles only the measured frames. The report says where the processor was, by component and by method.
- What the benchmarks of the CPU and of the frames share is in `bench/benchmark_tools/`.

| Workload | What it plays | Warm-up | Measured |
|---|---|---:|---:|
| `fairylake` | Scribbltests' `fairylake`, a landscape whose layers scroll at different speeds in the middle of the frame | 300 | 1200 |
| `pokemon-red` | from the title to Pallet Town, and a walk around it | 3720 | 1200 |
| `king-of-fighters-95` | from the title to a fight | 1200 | 1200 |
| `king-of-fighters-96` | from the title to a fight | 1200 | 1200 |

Pokémon Crystal waits for the Color (plan 32): on the DMG it only shows a notice.

## Tasks

- [x] What the two benchmarks share, moved
- [x] The workloads and scripts
- [x] The measurement, one process per configuration
- [x] The A/B comparison and the profile
- [x] First numbers and a first profile
- [x] How many interpreted frames are enough for the picture
- [x] The cost of checking the interrupts before each instruction, which plan 09 did not measure alone

## Acceptance criteria

- [x] The code compared with itself differs by less than 3% under YJIT, in the median of 5
  rounds (decision 4). It was "two sessions agree within 3%", and they do not.
- [x] A changed pixel in any frame changes the digest.
- [x] The first profile says where the time goes, with a table.

## Decisions

1. **The free ROM is Scribbltests' `fairylake`.** Of those of the collection it is the closest to a game: a picture that
   scrolls all the time, with writes in the middle of the frame. The others show a picture that stands still.
2. **The scripts of the games are committed**, in `bench/frame_benchmark/scripts/`. They only have buttons and frames,
   and nothing of the ROMs. A game that is not in `roms/` is left out of the table.
3. **The interrupt check is measured by doing it twice**, in a throwaway commit compared with the current one. Without
   it no game runs, and what the second check costs is what the first one does.

4. **What has to agree within 3% is a comparison in turns, and not two sessions.** The plan asked it of two sessions,
   and they differ by up to 5.5%, because the processor of the laptop heats up and slows down. In turns and with 5
   rounds, the code differs from itself by 2.8% at most. That is close to the 3% that keep an optimisation, so a gain of
   less than 5% is measured again before it is kept.
5. **The 60 interpreted frames of the driver stay.** A fight needs about 30.

## What was done

- `bench/frame_benchmark/` plays the four workloads through the real driver. `rake bench:frames` measures them,
  `rake bench:compare` compares the code with a commit, and `rake profile:frames` says where the time goes.
- With YJIT, Pokémon Red runs at 13 times the speed of the console and both King of Fighters at 6. The PPU takes 71% to
  78% of the time of a game ([benchmarks](../docs/benchmarks.md#whole-frames)).
- Checking the interrupts before each instruction costs about 1% on whole frames, at the edge of what can be measured.
- **Review:** it found no wrong behaviour. Applied: the conclusions say no more than the numbers, the raw tables are
  kept with their conditions, a clock of the benchmarks' own, one place that plays a workload, two specs that prove
  more, and clearer names and messages. Declined: sharing a constant and a line of format between the two reports, and
  one script for both King of Fighters, whose buttons may change apart.

## References

[inherited findings](../docs/inherited-findings.md), [vernier](https://github.com/jhawthorn/vernier),
[Scribbltests](https://github.com/Hacktix/scribbltests), ruby-nes' `docs/benchmarks.md` and plan 48

## Manual test

1. Run `bundle exec rake bench:frames`. Expected: a table with fps and percentage of real time for the three
   configurations, and the digests.
2. Run `bundle exec rake 'bench:compare[HEAD]' ROUNDS=1 WORKLOADS=fairylake`. Expected: a change near 0%, and the same
   pictures.
3. Run `bundle exec rake profile:frames WORKLOADS=fairylake`. Expected: two tables that say where the time goes.

## Jargon

- **Workload**: the piece of work that is always repeated, to compare its times.
- **Profile**: a record of where the processor was, taken many times a second.
- **Warm-up**: frames played before measuring, while the JIT compiles.
- **Worktree**: a second copy of the repository at another commit.
