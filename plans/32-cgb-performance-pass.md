# 32 — CGB performance pass

**Status:** done (2026-12-25)
**Depends on:** [27](27-dmg-games-on-cgb.md), [29](29-vram-dma.md), [30](30-mbc3-clock.md), [31](31-cgb-sound.md)
**Loop:** performance loop

## Goal

The Color reference game at real speed with sound under YJIT, double speed included.

## In plain words

The same work as plan 24, now for the Color, which gives the emulator up to twice as many instructions per picture.

## Context

- In double speed a frame has up to 35 112 machine cycles, against 17 556 (70 224 dots at 2 and at 4 dots each).
- Pokémon Crystal never changes the speed in its first 8940 frames, from the opening to a walk in New Bark Town.

## Scope

In: the performance loop on CGB workloads.
Out: anything that changes the output.

## Design notes

Profile first: more instructions per frame may move the time from the PPU to the CPU and the bus.

## Tasks

- [x] Workloads: the reference game, and one in double speed
- [x] The loop
- [x] Final numbers

## Acceptance criteria

- [x] Pokémon Crystal holds 59.73 fps with sound in the window. **Milestone M8.** 59.67 over five minutes on a hot
  laptop, with 3 or 4 gaps in the sound, which are [explained](../docs/benchmarks.md#the-color-in-a-window).
- [x] A double-speed workload does too, or the gap is documented.
- [x] The DMG numbers did not get worse. This plan did not change them; plans 25 to 31 had cost them 1% to 2%.

## Decisions

The user said to go on up to M8 with no approval of each plan, so these are the recommended answers.

1. **The workload at double speed is Blargg's `cpu_instrs`**, which doubles the speed of the Color, and which anybody
   can fetch. None of the user's games uses double speed. It is harder on the CPU than a game, which rests until the
   next picture, and easier on the drawing. It goes back to normal speed between its parts, so only frames of one part
   are measured. To see both together, Pokémon Crystal was also forced to double speed by hand.
2. **An idea is judged by the instructions of the processor too**, and not only by the time. The laptop gets so hot that
   the same code varies by 20%. The number of instructions is the same in each run, whatever the temperature. It says
   which ideas are worth timing, and the time decides: an idea stays if it gives 3% in some game, and makes none slower.

## What was done

- Two workloads of the Color: a walk in Pokémon Crystal, and a program at double speed.
- One change was kept, and made Pokémon Crystal 13% faster: two comparisons that YJIT makes a call, one in the noise and
  one in the STAT interrupt, are written in another way. Three ideas were discarded
  ([the numbers](../docs/benchmarks.md#the-color-plan-32)).
- Pokémon Crystal has room to spare: 7.9 times the speed of the console, with no window.
- In the window, the rare gaps in the sound come from frames in which YJIT compiles new code, and from others in which
  the processor stalls, with no more work than usual. The cause of these is not known.
- The review found that `==` between booleans is no call, which made the code clearer; that the benchmark could no
  longer compare with commits from before the Color; and that the program at double speed was not always at double
  speed. All were corrected, and everything was measured again.

## References

[inherited findings](../docs/inherited-findings.md), `docs/benchmarks.md`

## Manual test

1. Play Pokémon Crystal for five minutes with the frame rate on. Expected: about 59.7 all the time.

## Jargon

None new.
