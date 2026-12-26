# 40 — ZJIT as the default

**Status:** pending
**Depends on:** [39](39-ruby-4-1.md)
**Loop:** performance loop

## Goal

Find out whether the emulator can play with ZJIT without stalls that are heard, and make it the default JIT if so.

## In plain words

On Ruby 4.1 the newer compiler, ZJIT, makes our games faster on average than YJIT. But when it compiles, the game stops
for longer, and the sound has a hole. We try to spread or hide that work. If it works, ZJIT becomes the default; if not,
we write down why.

## Context

- The numbers of both JITs on Ruby 4.1.0, and why YJIT stayed, are in [plan 39](39-ruby-4-1.md).
- The sound that waits for the card lasts 33.5 thousandths of a second
  ([benchmarks](../docs/benchmarks.md#the-pace-of-the-sound-card)). A longer frame is a gap.
- In the commercial games, the slowest frame took 120 to 162 thousandths of a second with ZJIT and 41 to 91 with YJIT.
  It is the frame 60, in which the JIT starts.
- ZJIT stops again later, for 46 to 95 thousandths, always in the same frames of each game, and YJIT does not
  ([benchmarks](../docs/benchmarks.md#ruby-41-plan-39)). So hiding the start is not enough.

## Scope

In: when and how the JIT compiles, the options that it gets, the default JIT.
Out: anything that changes the picture or the sound.

## Design notes

Paths to try. None was tried against the stalls:

- **Spread the compilation.** Ruby 4.1 has `RubyVM::ZJIT.max_compile_time_ns=`: ZJIT stops compiling when it reaches
  that total, until it is raised ([NEWS](https://github.com/ruby/ruby/blob/v4.1.0/NEWS.md)). Raised a little at each
  frame, no frame pays for all of it. YJIT has the same, and may gain as well.
- **Compile where nobody hears**: start ZJIT with the first frame, or later than the frame 60. By itself this does not
  touch the later stalls. The JIT starts late because of a defect seen in YJIT. In a single run of fairylake on 4.1.0,
  ZJIT from the start gave 2249 frames a second, against 2285.
- **Give it the 50 profiles without asking the user.** Ruby takes the option only when it starts, so the program could
  start Ruby again with it. Or find why they matter, with `--zjit-stats`, and change the code so that they do not.
- **Look at what ZJIT gives up on** in `cpu-instructions`, the one workload where it loses without the 50 profiles, with
  `--zjit-trace-exits`.
- **Wait.** A 4.1.x may shorten the stalls.

## Tasks

- [ ] Measure the stalls in the repository's own benchmark, from the start of the JIT on
- [ ] The loop, one path at a time
- [ ] The five minutes in the window, with each JIT
- [ ] The default JIT, and the documents that explain it

## Acceptance criteria

ZJIT becomes the default only if all of these are true. If not, the plan ends with the reason written down.

- [ ] In five minutes of each reference game in the window, the sound has no more gaps than with YJIT.
- [ ] No workload is slower than with YJIT.
- [ ] The user has no option to type.
- [ ] The digests are the same.

## Open decisions

1. Whether the program may start Ruby again to give it an option, if that is what it takes.

## References

[NEWS for 4.1.0](https://github.com/ruby/ruby/blob/v4.1.0/NEWS.md),
[ZJIT's documentation](https://github.com/ruby/ruby/blob/v4.1.0/doc/jit/zjit.md),
[benchmarks](../docs/benchmarks.md)

## Manual test

1. Play each reference game for five minutes, with the frame rate on. Expected: about 59.7 frames a second, ZJIT in the
   green text, and no hole in the sound after the first second.

## Jargon

- **Stall**: a frame that takes much longer than the others, here because the JIT is compiling.
- **Profile**, in ZJIT: a look at how a method is used, taken before compiling it.
