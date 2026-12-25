# 31 — CGB sound

**Status:** done (2026-12-25)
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

- [x] Rules per model, as objects
- [x] PCM12 and PCM34
- [x] SameSuite, one ROM at a time
- [x] What the ROMs show to be the same on the DMG: the envelope and the sweep

## Acceptance criteria

- [x] `cgb_sound.gb` passes.
- [x] SameSuite's 70 sound ROMs have a result each; the failures are gaps with a reason.

## Decisions

1. **All 63 of SameSuite's ROMs that speak of revision E are required.** With only PCM12 and PCM34, 39 passed. The other
   7 have the name of other revisions (`-A`, `-cgb0`, `-cgbB`, `-cgb0B`, `-cgb0BC`), whose sound is not ours, so they
   have to fail.
2. **Each model gives the `Apu` the classes of its four channels**, so nothing asks which console it is. Those of the
   Color, in `Cgb::Sound`, inherit from those of the DMG and change what is different.
3. **The envelope and the sweep are the same in the two consoles**, with one small rule of each model. SameBoy has them
   so ([apu.c](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c)), SameSuite judges them on the Color and
   Gambatte on the DMG. This closes a known gap: the 139 ROMs of Gambatte's `sound` for the DMG pass now, and it was
   138.
   So the sound of the games of the DMG changes a little.
4. **Gambatte measured a Color of revision C, and we are revision E.** They differ in how a note starts: in E, a new
   note may take the wave one step ahead (SameBoy says so, and SameSuite's `channel_1_restart` and others need it).
   The ROMs `ch1_duty*` and `ch1_init_pos*` of Gambatte hear that step, so some fail, as SameBoy says that they would on
   our console: 139 of the 161 for the Color pass, and it was 143. With the rule turned off, 159 pass. The other two are
   known gaps.
5. **Where the sound is after the boot of the Color comes from Gambatte**, as on the DMG. With the rule of decision 4
   turned off, only one position of the wave makes its eight `ch1_init_pos` pass, of those at a whole number of machine
   cycles.
6. **The sound after a change of speed stays a known gap.** We tried to move the wave by 0 to 4 dots, in each direction
   of the change, and 14 of the 24 ROMs of `speedchange` that differ still did, though not always the same ones.
7. **What a write to the period of the noise does to its random numbers is followed only in part.** SameBoy has tables
   of it, and says that they are different from console to console, and even from one time to the next. SameSuite needs
   none of them.
8. **A new duty is heard from the next step of the wave on, in both consoles.** In SameBoy, on the Color, it is also
   heard when the volume changes first. Gambatte's `ch1_duty0_to_duty3_pos3` and `_pos3_2`, made on a real Color, fail with
   that and pass without it (with the rule of decision 4 turned off). SameSuite passes both ways.
9. **A period written together with a step of a pulse is used at once, on the DMG too**, as in SameBoy. This plan had it
   only for the Color, and the review saw it. No ROM that we have judges it on the DMG.
10. **After a change back to the normal speed, the CPU looks at the sound between two of its ticks**, which are 2 dots
    apart. No document says what happens then. The noise takes the tick before.

## References

[Audio details](https://gbdev.io/pandocs/Audio_details.html), [SameSuite](https://github.com/LIJI32/SameSuite)

## What was done

- The four channels of the Color are in `Cgb::Sound`, and inherit from those of the DMG. `Cgb::SoundLevels` has PCM12 and
  PCM34.
- The envelope and the sweep were made again for both consoles, with the times of the hardware. So the sound of Pokémon
  Red changed a little, and that of the two King of Fighters did not. No picture changed.
- `cgb_sound` passes, and so do the 63 ROMs of SameSuite for our revision. On the DMG, all of Gambatte's `sound` do.
- The review ran thousands of random programs in SameBoy itself and here, and found four differences that no ROM sees.
  They are fixed. With no change of duty, about 1 program in 1000 still differs, most because of an error of SameBoy.
- Playing Pokémon Crystal at the other speed found an error that ended the emulator, in a noise after a change back to
  the normal speed. It is fixed (decision 10).

## Manual test

1. Run `MODEL=cgb bundle exec rake test_roms:run ROM='blargg/cgb_sound/cgb_sound.gb'`. Expected: "ok" after each number
   from 01 to 12, and "Passed".
2. Run `MODEL=cgb bundle exec rake test_roms:run ROM='same-suite/apu/channel_4/channel_4_align.gb'`. Expected: "The ROM
   passed."
3. Play some minutes of a game for the Color: `bundle exec exe/ruby-gbc roms/<file>`. Expected: the music sounds as it
   should, with no clicks and no wrong notes. Nobody has listened to it yet: only the test ROMs judged it.
4. Play some minutes of a game for the DMG, which has small changes too. Expected: the same.

## Jargon

- **PCM12, PCM34**: registers that show the channels' output as numbers.
- **Envelope**: the volume of a note that goes up or down by itself.
- **Sweep**: the pitch of the first channel that slides by itself.
- **Period**: how long a step of a wave lasts. The shorter it is, the higher the note.
- **Shift register**: the row of bits that the noise comes from. At each step they move one place.
- **Revision**: one of the versions of the chip. Ours is the CPU CGB E.
