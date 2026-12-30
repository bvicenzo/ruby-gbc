# Inherited findings

What [ruby-nes](https://github.com/bvicenzo/ruby-nes) already proved about fast Ruby. **It is not tested again from
scratch.** Each row was checked against its source in ruby-nes (commit `c713785`) on 2026-12-23.

## How to read this

- **These are findings about Ruby, not about the Game Boy.** Nothing here is a source for a hardware fact.
- Percentages come from a NES workload. They are evidence, not predictions for this emulator.
- **A finding is reopened only by** a new Ruby version, a profile of ruby-gbc that contradicts it, or a hardware
  difference that removes its premise. The last column adds what is specific to a row.
- **Status:** *adopted* means designed in from the start. *Repeated here* means that the i7 below showed it too, still
  on the NES workload. When a plan of this project confirms or overturns a row, it says so here.
- "Decision" and "plan" numbers in the source columns are ruby-nes'.

## Conditions

| Name | Machine and Ruby | Used by |
|---|---|---|
| Mac | Intel Core i5-8257U, macOS 15, Ruby 4.0.9 | plans 10 to 33 |
| i7 | Intel Core i7-1185G7, Linux, Ruby 4.0.10, on the `performance` power profile | plans 39, 48 and 51, and the repetition below |

The kickoff brief gave the i7 and Ruby 4.0.10 for all the numbers. The sources say otherwise for plans 10 to 33, so each
row names its own conditions. The Mac is no longer used; this project measures on the i7.

**Workloads.** "Frames" is Super Mario Bros. 3, world 1-1 with audio and no window, 1200 warm-up frames and then runs of
60. "CPU" is nestest alone.

**Reference (i7, plans 48 and 51, frames):** 88.7 fps under YJIT; 70.8 under ZJIT, 76.6 after plan 51; 26.9 without a
JIT.

## Repeated on this machine

ruby-nes' history was run again on the i7 with Ruby 4.0.10 under YJIT on 2026-12-23: `bench/frame.rb --runs 3` at the
last commit of each plan, in two rounds that visited every commit in turn. The picture and audio digests were the same
at every commit.

| Up to plan | Round 1, fps | Round 2, fps | Mean ms per frame | Change | Change on the Mac |
|---|---:|---:|---:|---:|---:|
| 24, everything emulated (`97f3339`) | 19.8 | 23.0 | 46.98 | | |
| 25, inline flag tests and the renderer as a pipeline (`7f4a3d3`) | 32.9 | 33.0 | 30.35 | -32% | -39% |
| 28, ranges of dots (`3d39353`) | 40.9 | 41.0 | 24.42 | -20% | -16% |
| 29, the APU in runs (`5d18bf0`) | 51.6 | 51.7 | 19.35 | -21% | -18% |
| 30, a tile at a time (`1a8fc60`) | 72.6 | 72.2 | 13.80 | -29% | -27% |
| 31, sprites and the horizontal blank (`249dabb`) | 92.5 | 93.0 | 10.78 | -22% | -24% |
| 33, triangle and noise within runs (`fee872d`) | 91.2 | 91.3 | 10.96 | +2% | |
| 51, the current version (`25db387`) | 88.9 | 85.9 | 11.45 | +4% | |

"Change" is in time per frame against the row above; the Mac's comes from the fps table of ruby-nes' README.

- **Every large step holds on this machine**, each a little stronger or weaker than on the Mac. The architecture these
  steps led to is safe to start from.
- Plan 33 brings nothing on this workload. Its gain is in the peaks of another game, so it is not contradicted.
- The last row adds the later features and the fidelity pass, and its rounds differ by 3%: read it as "about the same".
- The first row was measured in a separate session on the same day, in turns with plan 25 again, and its -32% compares
  the two within that session (-33% and -31% by round). That session was noisy: the machine was in light use, runs of
  the first row spread by 7% to 8%, and plan 25 read 29.4 and then 33.1 fps. Take the size of that step as approximate.
- Commit `97f3339` does not load as it stands, because the commit before it deleted `ppu/background_shifters.rb` while
  it was still required. The file was put back in a scratch copy; ruby-nes was not touched.

## Adopted from the start

| Finding | Evidence | Source | Conditions | Status | Reopened by |
|---|---|---|---|---|---|
| Flag tests on hot paths are inline operators; `anybits?` and `nobits?` elsewhere | The predicates are C calls: a frame went from 70.9 to 54.5 ms (-23%) | plan 25, decision 72 | Mac, frames, YJIT | adopted; plan 25 as a whole repeated here | a Ruby that inlines them: **open again**, not measured on Ruby 4.1. Its NEWS promises it only for ZJIT and for methods written in Ruby, and these are still in C |
| Opcode dispatch is a two-level `case`, on the high nibble and then the low one | Against one 256-way `case`: +21% YJIT, +261% ZJIT, -6% no JIT. A table of lambdas: -16% under YJIT | plan 10 | Mac, CPU | adopted; on the i7 the lambdas are -12.7% YJIT, +8.3% ZJIT, +1.6% no JIT (plan 48) | the SM83's second table, `$CB`: decoded by fields it is no faster (plan 09) |
| Memory is an `Array` of Integer | Under YJIT a binary `String` is -3.6% and `IO::Buffer` -24% | plan 10, decision 2 | Mac, CPU | adopted; on the i7 `String` is -4.7% and `IO::Buffer` -21.3% (plan 48) | |
| One boolean instance variable per flag, composed into a byte only when needed | About +5% under YJIT | plan 10, decision 6 | Mac, CPU | adopted | the SM83 computes H often: a profile that shows it |
| Banked memory is read through a table of window offsets | About 3%, kept for the flexibility | plan 19, decisions 46 and 52 | Mac, CPU | adopted | |
| Components push their interrupts; the CPU does not query them | A query per step cost about 8% under YJIT | decision 25 | Mac, CPU | adopted | |
| Components catch up only at register accesses and at the next predictable event | About -7% per frame for the PPU; with runs of quiet cycles, -18% for the APU | plans 28 and 29, decisions 74, 78 and 79 | Mac, frames, YJIT | adopted, with the Game Boy's exact access times (architecture decision 6); both plans repeated here | games that poll or write in the middle of lines more than expected |
| Pixels are produced a tile at a time in unrolled code, with a per-dot path for partial tiles | -15% per frame, then -27% with precomputed tables. Calls per pixel cost more than their arithmetic | plans 28 and 30, decisions 76, 83 and 84 | Mac, frames, YJIT | adopted; both plans repeated here | mode 3's variable length, if whole tiles prove rare |
| Muted channels, and channels at very short periods, must not cut the APU's runs | One game's peaks went from about 30 ms a frame to 18 | plan 33, decisions 94 to 96 | Mac, frames of another game | adopted | |
| No shift by a varying amount on hot paths; multiply by a power of two from a table | YJIT turns such a shift into a method call | plan 30, § Hot paths | Mac, frames | adopted | a Ruby that compiles them: **open again**, not measured on Ruby 4.1 |
| A long catch-up loop calls a method per step instead of holding the body | 4.2 ms with the body inline against 2.2 | plan 29, decision 82 | Mac, YJIT | adopted | |
| No value on a hot path changes class after boot | +8.4% frames under ZJIT, +1.1% under YJIT | plan 51, decision 148 | i7, frames | adopted | |
| Colours are converted on the GPU, uploaded with `put_array_of_uint16` | Presenting a frame went from about 3.2 to 0.8 ms | plan 32, decision 92 | Mac, window | adopted | |
| raylib is the window backend, paced by the audio | Installs with the bundle on every system; tied with SDL3 on speed | plan 17 | Mac, window | adopted | |
| On Linux, ask PulseAudio or PipeWire for 15 ms of latency before opening the device | 53.4 to 60 fps in the window | plan 39, decision 106 | i7, window | adopted, with 4 ms: 15 are too many for a sound card faster than 48 kHz ([benchmarks](benchmarks.md#the-pace-of-the-sound-card)) | |
| No Ractors | The components are coupled at cycle granularity | `plans/README.md`, § Backlog | | adopted | |

## To measure once here, then settle

| Question | What ruby-nes found | Settled by |
|---|---|---|
| The default JIT. **Settled: ZJIT, since plan 40.** On Ruby 4.0.10 YJIT had about twice its speed ([benchmarks](benchmarks.md#zjit-with-more-profiles)). On 4.1.0 ZJIT is the faster, and its stalls, which kept YJIT the default for a while, are now shorter than those of YJIT ([benchmarks](benchmarks.md#zjit-without-holes-in-the-sound)) | YJIT led on every workload. The gap did not close steadily: see below | plan 24 |
| Readable `Bits` helpers on per-instruction paths. **Settled: not on hot paths**, they cost 7% under YJIT, 9% under ZJIT and 8% with no JIT here, on Ruby 4.0.10 ([benchmarks](benchmarks.md)). **Open again**: on 4.1.0 the CPU alone loses 0.4% under YJIT and 2% under ZJIT, in noisy rounds ([benchmarks](benchmarks.md#ruby-41-plan-39)), and whole games were not measured | Nothing measurable under YJIT (+3.1% on the Mac, +2.2% on the i7, within the noise); -14% and -9.3% without a JIT, -6.4% under ZJIT on the i7. "Readable is slow" was true of flag predicates and per-pixel calls, not of every helper | plan 09 |
| The cost of checking interrupts at every instruction. **Settled: it stays as it is.** On whole frames a second check beside the first costs about 1%, at the edge of what can be measured ([benchmarks](benchmarks.md#whole-frames)). The check itself may cost a little more. What cost 14% beside it, asking each device to catch up, is gone since plan 09 | Inlining it gave 14% to 16% on the CPU alone, but skipping it at rest only about 1% on frames | plan 09, then 19 |
| ZJIT's profiling depth. **Settled: 50 is the best here too**, with +13% and +30% on Ruby 4.0.10, and from nothing to +17% on 4.1.0 ([benchmarks](benchmarks.md#zjit-with-more-profiles)). Ruby takes the option only when it starts, so nobody gets it: with the opcode tables in rows it gave nothing in one game ([plan 40](../plans/40-zjit-as-the-default.md#decisions)) | `--zjit-num-profiles=50` gave +13.2% | plan 24 |

**A correction to the kickoff brief.** It says that YJIT led "by less with each round", with ZJIT reaching 85% of it.
The benchmarks show an oscillation: ZJIT's speed on frames as a share of YJIT's was 66% after plan 25, 70% after 28, 89%
after 29, 85% after 30, 72% after 31, 80% in plan 48 and 85% after plan 51. The first five are from the Mac. Each
optimisation helped one JIT more than the other, so the question stays open for this workload.

## Found here

| Finding | Evidence | Source |
|---|---|---|
| YJIT must start after some interpreted frames | The CPU alone went from 9.1 to 31.8 million machine cycles a second. ruby-nes measures with the JIT on from the start, so its numbers may hide the same | [benchmarks](benchmarks.md#the-jit-starts-late) |
| YJIT may need more interpreted frames for a whole game than the 10 of the CPU alone: one fight needed about 30 | A fight went from 304 to 379 frames a second | [benchmarks](benchmarks.md#whole-frames) |
| ZJIT compiles a method whole, and neither its limit of time nor less inlining cuts one short. Large methods are what stops the game | The table of 256 instructions took over 100 thousandths of a second; split in 16 methods, the longest compilation of Pokémon Crystal took 3.5 | [benchmarks](benchmarks.md#zjit-without-holes-in-the-sound) |
| ZJIT keeps at most 4 versions of a method, and may use them up in the first game of the program | A second game with another mapper took twice the cycles that YJIT takes; with 16 versions the loss is gone | [benchmarks](benchmarks.md#zjit-without-holes-in-the-sound) |
| ZJIT may start with the first frame, and YJIT may not | With ZJIT the first frames do little, so there is little to compile in each | [benchmarks](benchmarks.md#zjit-without-holes-in-the-sound) |
| Drawing a tile at a time beats dot by dot here too | -33% of the time of drawing, under YJIT | [benchmarks](benchmarks.md#the-background) |
| A pull toward the next event, kept as one number, beats asking each device | +14% under YJIT | [benchmarks](benchmarks.md#the-devices-called-by-deadline) |
| `!=` between booleans, and `==` between a number and `nil`, are calls for YJIT; `==` between booleans is not | +13% frames in Pokémon Crystal, by two comparisons | [benchmarks](benchmarks.md#the-color-plan-32) |
| On a hot laptop, count the instructions of the processor to judge an idea, and the time to confirm it | The time varied by 20% between equal runs, and the count by less than 0.1% | [benchmarks](benchmarks.md#the-color-plan-32) |

## Tried and discarded

Not to be retried without a new reason.

| Idea | Result | Source |
|---|---|---|
| A whole tile as a `while` loop with a `case` | about 48 ms a frame, against 40 for the per-dot path it was to replace | plan 28 |
| `Array#pack` to upload the frame | 2.24 ms, against 0.35 for `put_array_of_uint16` | plan 32 |
| Skipping the interrupt check at rest | about 1% on frames | plan 51 |
| Replacing `super` on pattern reads | about 2%, under ZJIT only | plan 51 |
| Isolated YJIT microbenchmarks as evidence | misleading by up to 4 times | `docs/benchmarks.md` |

## Not transferable

Whatever rests on the NES PPU's fixed timing, its attribute tables, its sprite evaluation, or MMC3's A12 counter. The
model of charging a whole instruction's cycles at once does not transfer either: the SM83 accesses memory on several
cycles of one instruction ([architecture](architecture.md#clock-model)).

The Game Boy's mode 3 varies in length, and double speed gives the CPU more work per frame, so expect a different
profile. Profile before assuming where the time goes.

## Later experiment

Spinel, matz's ahead-of-time compiler, ran the unchanged ruby-nes core with no window. Its plan 54 measured it on
2026-12-28 on the same computer, Ruby 4.1.0 and Spinel 2026.12.22.1 as here: with type hints it is 1.5 times as fast as
ZJIT and 2.2 times as fast as YJIT, and without them slower than both
([its report](https://github.com/bvicenzo/ruby-nes/blob/ff23d0b/docs/spinel.md)). The 2.75 times of its plan 26 came
from a Mac, Ruby 4.0.9 and an older Spinel, and are no longer the number to compare with.

Plan 38 repeated it here:

- **Confirmed:** the core compiles almost as it is, plays the same as in Ruby, and without type hints is slower than
  both JITs. Whole games run at 54% to 75% of the speed of YJIT.
- **Transferred only in part:** the gain of the type hints. With them the games run about as fast as with YJIT, 91% to
  103%, and at 78% to 90% of the speed of ZJIT at best. What helped most was ruby-nes' way of looking for where the
  first value with no type is born ([Spinel](spinel.md#where-the-types-are-lost)).

The core stays free of metaprogramming, which is why Spinel needs only two lines written in another way, in a copy of
the code.
