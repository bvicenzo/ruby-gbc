# 19 — Frame benchmark

**Status:** pending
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

In: `bench/frame.rb`, `rake bench:frames`, `rake profile:frames`, `docs/benchmarks.md`, a script to compare two commits.
Out: optimisations (plan 24).

## Design notes

- The JIT starts after some interpreted frames, as in plan 09. How many are enough for the picture is measured here.
- The cost of checking the interrupts before each instruction was not measured alone in plan 09. It is measured here.
- Workloads: one free test ROM that scrolls or draws sprites, and one per reference game present, each with an input
  script.
- `rake bench:compare[base]` runs the base commit from a worktree, alternating with the current one.
- `vernier` joins the Gemfile here for profiles.
- Digests of frames, and of samples from plan 21 on, are printed beside the speed.

## Tasks

- [ ] The workloads and scripts
- [ ] The measurement, one process per configuration
- [ ] The A/B comparison and the profile
- [ ] First numbers and a first profile

## Acceptance criteria

- [ ] Two sessions agree within 3% under YJIT.
- [ ] A changed pixel in any frame changes the digest.
- [ ] The first profile says where the time goes, with a table.

## Open decisions

1. Which free ROM. Recommendation: choose among those of the test collection by looking at them when the plan starts.

## References

[inherited findings](../docs/inherited-findings.md), ruby-nes' `docs/benchmarks.md` and plan 48

## Manual test

1. Run `bundle exec rake bench:frames`. Expected: a table with fps and percentage of real time for the three
   configurations, and the digests.

## Jargon

- **Warm-up**: frames played before measuring, while the JIT compiles.
- **Worktree**: a second copy of the repository at another commit.
