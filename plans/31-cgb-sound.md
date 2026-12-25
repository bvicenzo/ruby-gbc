# 31 — CGB sound

**Status:** in progress (base f14d3ca)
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
- `Cgb.sound_after_boot` was that of the DMG until this plan. Seventeen ROMs of Gambatte's `sound` failed on the Color
  because of it and of the rules of the channels ([the table](../docs/test-roms.md#how-many-pass)).

## Tasks

- [ ] Rules per model, as objects
- [ ] PCM12 and PCM34
- [ ] SameSuite, one ROM at a time
- [ ] What the ROMs show to be the same on the DMG: the envelope and the sweep

## Acceptance criteria

- [ ] `cgb_sound.gb` passes.
- [ ] SameSuite's 70 sound ROMs have a result each; the failures are gaps with a reason.

## Decisions

1. **All 63 of SameSuite's ROMs that speak of revision E are required.** With only PCM12 and PCM34, 39 passed. The other
   7 have the name of other revisions (`-A`, `-cgb0`, `-cgbB`, `-cgb0B`, `-cgb0BC`), whose sound is not ours, so they have
   to fail.
2. **Each model gives its four channels** (`sound_channels`), so nothing asks which console it is. Those of the Color
   inherit from those of the DMG and change what is different.
3. **The envelope and the sweep are the same in the two consoles**, with one small rule of each model. SameBoy has them
   so ([apu.c](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c)), SameSuite judges them on the Color and
   Gambatte on the DMG. This closes a known gap: the 139 ROMs of Gambatte's `sound` for the DMG pass now, and it was 138.
   So the sound of the games of the DMG changes a little.
4. **Gambatte measured a Color of revision C, and we are revision E.** They differ in how a note starts: in E, a new
   note may take the wave one step ahead (SameBoy says so, and SameSuite's `channel_1_restart` and others need it).
   The ROMs `ch1_duty*` and `ch1_init_pos*` of Gambatte hear that step, so some fail, as they would on our console. With
   the rule turned off they pass, so nothing else is wrong in them.
5. **Where the sound is after the boot of the Color comes from Gambatte**, as on the DMG: only one position of the wave
   makes its eight `ch1_init_pos` pass, with the rule of decision 4 turned off.
6. **The sound after a change of speed stays a known gap.** No single correction makes Gambatte's `speedchange` pass, and
   they are of revision C.
7. **What a write to the period of the noise does to its random numbers is followed only in part.** SameBoy has tables
   of it, and says that they are different from console to console, and even from one time to the next. SameSuite needs
   none of them.

## References

[Audio details](https://gbdev.io/pandocs/Audio_details.html), [SameSuite](https://github.com/LIJI32/SameSuite)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='blargg/cgb_sound/cgb_sound.gb'`. Expected: all "ok" and "Passed".

## Jargon

- **PCM12, PCM34**: registers that show the channels' output as numbers.
