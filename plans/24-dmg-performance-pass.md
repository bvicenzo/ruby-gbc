# 24 — DMG performance pass

**Status:** in progress (base 2745868)
**Depends on:** [14](14-mode-3-timing.md), [19](19-frame-benchmark.md), [20](20-battery-saves.md), [23](23-audio-output.md)
**Loop:** performance loop

## Goal

The three DMG reference games at real speed with sound under YJIT, and then as far beyond as three discarded ideas in a
row allow.

## In plain words

Now we make it fast. We look at where the time goes, try one idea at a time, and keep only what is clearly faster and
changes nothing in the picture or the sound.

## Context

- Everything that ruby-nes learned was designed in from the start ([inherited findings](../docs/inherited-findings.md)),
  so this plan begins with a profile, not with a list.
- Peaks matter as much as averages: one slow frame is a crackle. There is one, when the JIT starts: the frame 60 takes
  about 60 thousandths of a second ([benchmarks](../docs/benchmarks.md#the-pace-of-the-sound-card)).

## Scope

In: profiles, A/B comparisons, kept optimisations rebuilt test-first, records of the discarded ones, the default JIT.
Out: anything that changes the output. A "fast mode" with less accuracy exists only if the user approves it.

## Design notes

- Rules of the performance loop in `CLAUDE.md`: digests equal and at least 3% under YJIT.
- Measure the average and the slowest 1% of frames.
- Settle here the two questions left by ruby-nes: the default JIT, and ZJIT's `--zjit-num-profiles`.
- Two ideas waited here for a decision, with their numbers for the CPU alone under YJIT
  ([benchmarks](../docs/benchmarks.md#verdicts-on-the-variants)): `window_distances` (+5% to +7%), tables of windows
  that hold distances, a little harder to explain; and `flat_work_ram` (+10% to +11%), no table on the first model, so a
  bus for each model. They are two ways of making the same read cheaper: at most one is kept.

## Tasks

- [x] Profile each reference game
- [x] The loop, one hypothesis at a time
- [x] Final numbers for the three configurations, in the README too

## Acceptance criteria

- [x] Pokémon Red, The King of Fighters '95 and The King of Fighters '96 hold 59.73 fps with sound in the window.
  **Milestone M6.**
- [x] The slowest 1% of frames stays under 16.7 ms, or the gap is documented. It is at most 3 ms with YJIT, and the one
  or two frames in which the JIT compiles are [documented](../docs/benchmarks.md#the-pace-of-the-sound-card).
- [x] All the test ROMs still pass.

## Decisions

The user said to follow the recommendations of the plans up to M7, so these are the recommended answers.

1. **The dot by dot drawing stays, and defines what is right.** Every faster way gives the same as so many of its dots,
   and a spec draws the same lines both ways and compares them.
2. **What is drawn many dots at a time is in a file of its own**, so that who wants to understand the hardware reads
   only the other.
3. **The ways of reading memory that waited here are not taken.** With the drawing at more than half of the time, the
   CPU and the bus are a quarter of it, so 10% of them is less than the 3% that an idea has to give. `flat_work_ram`
   would also need a bus for each model, right before the plan of the second one.

## What was done

- Six changes were kept, in a commit each, and five were discarded
  ([the numbers](../docs/benchmarks.md#the-drawing-of-whole-games)). Together, the four games run 31% to 85% faster.
- `LineDrawer::Leaps` has the drawing of many dots at once. `LineDrawer` went back to being only what the hardware does.
- Drawing 80 000 random scenes both ways found one that differed, which has a spec of its own now. The comparison also
  looks at when the line ends. Another 30 000, with the final code, had no difference. The review compared with a drawer
  that never leaps, and found one more, which no program can reach: two writes to LCDC in less than six dots. It has a
  spec too, and the specs now use such a drawer.
- YJIT stays the default. ZJIT gains 13% to 30% with `--zjit-num-profiles=50`, and still has about 60% of the speed,
  and half without the option.
- The games were played in a hidden window and muted, for five minutes each. Nobody listened to them.

## References

[inherited findings](../docs/inherited-findings.md), `docs/benchmarks.md`

## Manual test

1. Play each of the three games for five minutes with the frame rate on. Expected: about 59.7 all the time, and clean
   sound.

## Jargon

- **Profile**: a measurement of where a program spends its time.
