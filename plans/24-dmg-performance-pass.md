# 24 — DMG performance pass

**Status:** pending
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

- Two ideas wait here for the user's decision, with their numbers for the CPU alone under YJIT
  ([benchmarks](../docs/benchmarks.md#verdicts-on-the-variants)): `window_distances` (+5% to +7%), tables of windows
  that hold distances, a little harder to explain; and `flat_work_ram` (+10% to +11%), no table on the first model, so a
  bus for each model. They are two ways of making the same read cheaper: at most one is kept.

## Tasks

- [ ] Profile each reference game
- [ ] The loop, one hypothesis at a time
- [ ] Final numbers for the three configurations, in the README too

## Acceptance criteria

- [ ] Pokémon Red, The King of Fighters '95 and The King of Fighters '96 hold 59.73 fps with sound in the window.
  **Milestone M6.**
- [ ] The slowest 1% of frames stays under 16.7 ms, or the gap is documented.
- [ ] All the test ROMs still pass.

## Open decisions

1. Any trade of readability for speed: the user decides each one.

## References

[inherited findings](../docs/inherited-findings.md), `docs/benchmarks.md`

## Manual test

1. Play each of the three games for five minutes with the frame rate on. Expected: about 59.7 all the time, and clean
   sound.

## Jargon

- **Profile**: a measurement of where a program spends its time.
