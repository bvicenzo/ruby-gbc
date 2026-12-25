# 31 — CGB sound

**Status:** pending
**Depends on:** [22](22-apu-wave-noise-mixer.md), [28](28-double-speed.md)
**Loop:** correctness loop

## Goal

The Color's differences in the sound hardware, down to the machine cycle.

## In plain words

The Color has the same four instruments with a few flaws fixed. We follow its behaviour closely enough to pass very
strict tests.

## Context

[Audio details](https://gbdev.io/pandocs/Audio_details.html): wave RAM reads, lengths kept or lost at power off, the
filter's factor, PCM12 and PCM34. SameSuite's sound tests are made for CPU CGB E, our revision
([notes](https://github.com/c-sp/game-boy-test-roms/blob/master/src/howto/same-suite.md)).

## Scope

In: the CGB's channel rules, PCM12 and PCM34.
Out: revisions other than E.

## Design notes

- SameSuite reads the channels' output through PCM12 and PCM34, so catching up must be exact at each read. Until this
  plan the two read 0 (plan 25).
- `Cgb.sound_after_boot` is that of the DMG for now, with its wave RAM, which the boot ROM of the Color fills. Seventeen
  ROMs of Gambatte's `sound` fail on the Color because of it and of the rules of the channels ([the
  table](../docs/test-roms.md#how-many-pass)).

## Tasks

- [ ] Rules per model, as objects
- [ ] PCM12 and PCM34
- [ ] SameSuite, one ROM at a time

## Acceptance criteria

- [ ] `cgb_sound.gb` passes.
- [ ] SameSuite's 70 sound ROMs have a result each; the failures are gaps with a reason.

## Open decisions

1. How many of SameSuite's ROMs are required. Recommendation: decide after the first run.

## References

[Audio details](https://gbdev.io/pandocs/Audio_details.html), [SameSuite](https://github.com/LIJI32/SameSuite)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='blargg/cgb_sound/cgb_sound.gb'`. Expected: all "ok" and "Passed".

## Jargon

- **PCM12, PCM34**: registers that show the channels' output as numbers.
