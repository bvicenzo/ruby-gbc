# 32 — CGB performance pass

**Status:** in progress (base 2c1bbcd)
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

- [ ] Workloads: the reference game, and one in double speed
- [ ] The loop
- [ ] Final numbers

## Acceptance criteria

- [ ] Pokémon Crystal holds 59.73 fps with sound in the window. **Milestone M8.**
- [ ] A double-speed workload does too, or the gap is documented.
- [ ] The DMG numbers did not get worse.

## Decisions

The user said to go on up to M8 with no approval of each plan, so these are the recommended answers.

1. **The workload at double speed is Blargg's `cpu_instrs`**, which doubles the speed of the Color, and which anybody
   can fetch. None of the user's games uses double speed. It is harder on the CPU than a game, which rests until the next
   picture, and easier on the drawing. To see both together, Pokémon Crystal was also forced to double speed by hand.
   It goes back to normal speed between its parts, so only frames of one part are measured.
2. **An idea is judged by the instructions of the processor too**, and not only by the time. The laptop gets so hot that
   the same code varies by 20%. The number of instructions is the same in each run, whatever the temperature. It says
   which ideas are worth timing, and the time decides: an idea stays if it gives 3% in some game, and makes none slower.

## References

[inherited findings](../docs/inherited-findings.md), `docs/benchmarks.md`

## Manual test

1. Play Pokémon Crystal for five minutes with the frame rate on. Expected: about 59.7 all the time.

## Jargon

None new.
