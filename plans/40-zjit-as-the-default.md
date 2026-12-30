# 40 — ZJIT as the default

**Status:** done (2026-12-30)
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

### What stops the game, found on 2026-12-30

The first path of this plan was to spread the compilation with `RubyVM::ZJIT.max_compile_time_ns=`. **By itself it does
nothing**: ZJIT stops between a method and the next, never in the middle of one, and the stall is one method.

- At the frame 60 it is `Cpu#execute`, the table of 256 instructions.
- At the frame 483 of The King of Fighters '96 it is `execute_prefixed`, the second table.

The King of Fighters '96, one run of each, on the i7-1185G7, by a script that is not kept. The pictures and the sound
were always the same:

| How | Slowest frame since the JIT started | Frames over 33.5 thousandths |
|---|---:|---:|
| YJIT, the code of `4bbbc5c` | 42 | 1 |
| ZJIT, the code of `4bbbc5c` | 139 | 2 |
| ZJIT, 1 to 8 thousandths of compilation a frame | 122 to 147 | 2 |
| ZJIT, less inlining, and 4 a frame | 118 to 132 | 2 |
| ZJIT, a method for each row of the tables, no limit | 41 | 1 |
| ZJIT, a method for each row of the tables, and 4 a frame | 33 | 0 |

The other workloads, one run of each: YJIT with the code of `4bbbc5c`, against ZJIT with the rows and 4 a frame.

| Workload | Frames a second | Slowest frame | Frames over 33.5 thousandths |
|---|---|---|---|
| fairylake | 1704, 2230 | 68, 24 | 1, 0 |
| pokemon-red | 1300, 1408 | 41, 22 | 1, 0 |
| king-of-fighters-95 | 626, 672 | 45, 34 | 1, 1 |
| cpu-instructions | 520, 559 | 61, 36 | 1, 1 |
| pokemon-crystal | 545, 651 | 83, 62 | 1, 2 (frames 60 and 710) |

## Scope

In: when and how the JIT compiles, the shape of the two opcode tables, the default JIT.
Out: anything that changes the picture or the sound.

## Design notes

- **A method for each row.** `execute` chooses the row by the high 4 bits, and calls the method of the row. The tables
  can still be compared with the published ones line by line.
- **An allowance for each frame.** Before each frame that runs, the limit of the JIT becomes what it has compiled so far
  plus the allowance, so no frame pays for all of the work. What is left waits for the next frame.
- **The benchmark must see the stalls.** Its table only had the frames after the warm-up, and the JIT starts in it. It
  works out the gaps too, from how much sound waits for the card.
- **The fair comparison is the new ZJIT against the YJIT of the base commit**, since the rows may slow YJIT down.
- **ZJIT starts with the first frame**, found in the loop: a game does little then, so there is little to compile in
  each frame. YJIT still starts after 60.
- **The allowance is no ceiling.** ZJIT asks for the limit only when the interpreter calls a method. A method that is
  called by compiled code is compiled at once.

Two risks to measure before the default changes:

- A second game in the same window, and a game after a state is loaded. YJIT loses 20% to 38% in the first and 3% to 26%
  in the second. ZJIT keeps at most 4 versions of a method
  ([its options](https://github.com/ruby/ruby/blob/v4.1.0/zjit/src/options.rs)), so it may lose more.
- Spinel must still compile the emulator.

## Tasks

- [x] The stalls in the repository's own benchmark, from the start of the JIT on
- [x] A method for each row of the opcode tables
- [x] The allowance in `Frontends::Jit`, given by the driver, and the same in the benchmark
- [x] The loop, one hypothesis at a time
- [x] The second game, the loaded state, and Spinel
- [x] The five minutes in the window, with each JIT
- [x] The default JIT, and the documents that explain it

## Acceptance criteria

ZJIT becomes the default only if all of these are true. If not, the plan ends with the reason written down.

- [x] In five minutes of each reference game in the window, the sound has no more gaps than with YJIT.
- [x] No workload is slower than with the YJIT of the base commit, in 5 rounds in turns.
- [x] The user has no option to type.
- [x] The digests are the same.
- [x] A second game in the same window, and a game after a state is loaded, run faster than the real console.

The numbers behind each one are in the [benchmarks](../docs/benchmarks.md#zjit-without-holes-in-the-sound). In the last
one, ZJIT is faster than the console and slower than YJIT when the second game has another mapper. The cause is known,
and its correction would change how the mappers are composed, so it is left for the user to decide.

## Decisions

Settled with the user on 2026-12-30, when the plan was approved.

1. **The opcode tables have a method for each row**, which changes the architecture decisions 5 and 26. It removes the
   cause of the stalls, and the tables still read as the published ones.
2. **ZJIT becomes the target of performance if it becomes the default**: the rule of the 3% and the slow examples of the
   CI go to it. YJIT is still measured, with no target, and may get a little slower. In this plan a step is kept if it
   shortens the stalls of ZJIT, changes no digest, and does not cost ZJIT more than 3%.
3. **The program never starts Ruby again to give it an option.** With the rows, the 50 profiles gave nothing in The King
   of Fighters '96: 688 frames a second against 701, one run each.
4. **A Ruby without ZJIT plays with YJIT, and one without both with none.** Until now, a Ruby without the preferred JIT
   played with none.

## What was done

- ZJIT is the default JIT and the target of performance. A Ruby without it plays with YJIT.
- Each row of the two opcode tables is a method, ZJIT starts with the first frame, and it may compile for 4 thousandths
  of a second in each frame.
- Against the YJIT of the base commit, in 5 rounds, the speed went up by 0.4% (The King of Fighters '95, a tie) to 28.9%
  (fairylake), with the same digests.
- In five minutes in the window, no reference game had more gaps than with YJIT: Pokémon Crystal had two with each, and
  the others had none with ZJIT.
- ZJIT is worse in two measures. A second game with another mapper costs almost twice what it costs with YJIT, still
  more than 3 times faster than the console. And `cpu-instructions`, a test ROM, went from no gap to 6 in the 5 rounds.
- The independent review found no defect in the code. It found documents that claimed more than was measured, which were
  corrected.
- The user played it and approved it.

## References

[NEWS for 4.1.0](https://github.com/ruby/ruby/blob/v4.1.0/NEWS.md),
[ZJIT's documentation](https://github.com/ruby/ruby/blob/v4.1.0/doc/jit/zjit.md),
[benchmarks](../docs/benchmarks.md)

## Manual test

1. Play each reference game for five minutes, with the frame rate on. Expected: about 59.7 frames a second, ZJIT in the
   green text, and no more than one or two short holes in the sound of Pokémon Crystal, as with `--jit yjit`, and
   none in the others.

## Jargon

- **Stall**: a frame that takes much longer than the others, here because the JIT is compiling.
- **Allowance**: how much time the JIT may spend on compiling in each frame.
- **Profile**, in ZJIT: a look at how a method is used, taken before compiling it.
