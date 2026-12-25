# 22 — APU: wave, noise and mixer

**Status:** in progress (base 13edfc2)
**Depends on:** [19](19-frame-benchmark.md), [21](21-apu-pulses.md)
**Loop:** plan loop, correctness loop

## Goal

The last two channels, the converters and the output filter, completing the DMG's sound.

## In plain words

The third instrument plays a tiny drawn wave, and the fourth makes noise for drums and explosions. Then everything is
mixed.

## Context

[Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html) (channels 3 and 4),
[Audio details](https://gbdev.io/pandocs/Audio_details.html): the LFSR, the converters, the high-pass filter and its
factor for the DMG, wave RAM read while playing, and the corruption caused by a trigger on the DMG.

## Scope

In: `Apu::Channel` and `Apu::ChannelWithEnvelope`, with what the channels share; `Apu::Wave`, `Apu::Noise`,
`Apu::HighPassFilter`, the digest of the samples.
Out: the CGB's differences (plan 31), the sound card (plan 23).

## Design notes

- The filter runs per output sample, with its factor raised to the length of a sample once.

## Tasks

- [x] The wave channel, its RAM and the DMG's oddities
- [x] The noise channel
- [x] The filter, and the level of the mixer
- [x] The digest of the samples, in the headless frontend, the command line and the frame benchmark

## Acceptance criteria

- [x] `dmg_sound.gb` passes, all 12 parts.
- [x] Mooneye's `boot_hwio-dmgABCmgb` and `bits/unused_hwio-GS` pass, now that every register exists.
- [x] The ROMs of Gambatte's `sound` folder about the third and the fourth channels pass.
- [x] Digests of samples are part of the frame benchmark.

## Decisions

1. **There is no class for the converters.** Plan 21 already has them in `Apu::Mixer`: a formula and a constant.
2. **The samples have half the level of plan 21.** The filter moves the wave up or down around the middle, and in the
   worst case that doubles its highest number, which has to fit in 16 bits. SameBoy gives each channel the same share.
3. **The filter works on the samples, with floating-point numbers**, as in the code of
   [Audio details](https://gbdev.io/pandocs/Audio_details.html#obscure-behavior). When no converter has power the output
   is 0 at once, and the filter stays as it was.
4. **The noise starts its period with the note.** A write to the period brings the next step nearer when the new one is
   shorter, and never takes it further. In SameBoy the clock of the noise goes on between notes, so the first step comes
   at another time, and the DMG has odd cases of some dots. No test ROM that we have judges it, and nobody hears it. It
   goes to the known gaps.
5. **The noise takes its steps one by one.** A table for the shortest periods, as in ruby-nes
   ([inherited findings](../docs/inherited-findings.md)), only comes if a measurement asks for it, in plan 24.
6. **The driver hands the samples of each frame to the frontend.** The headless one makes a digest of them, and plan 23
   plays them.

## What was done

- The 12 ROMs of `dmg_sound` pass, alone and in one, and so do Mooneye's two and the 26 of Gambatte about these
  channels. Three more of Gambatte pass that are about the picture: their stack is in the wave RAM.
- The delay of the first step of a wave comes from SameBoy, and Gambatte and Blargg agree with it to the dot.
- `ruby-gbc run` prints two digests now, of the pictures and of the sound, and the frame benchmark compares both.
- Cost: 5% to 7% of the frames a second, with YJIT ([benchmarks](../docs/benchmarks.md)). The slowest game still runs
  at 6 times the speed of the console.

The independent review found a click: the sample where the last converter lost its power, or the first got it back, was
filtered as if it had been so all along. Now it has its two parts. It also found that Pan Docs and SameBoy disagree
about the wave that a new note damages. No ROM that we have tells them apart, so ours follows Pan Docs, and the
difference is in the [known gaps](../docs/architecture.md#known-gaps).

## References

[Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html),
[Audio details](https://gbdev.io/pandocs/Audio_details.html)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='blargg/dmg_sound/dmg_sound.gb'`. Expected: 01 to 12 "ok" and "Passed".

## Jargon

- **LFSR**: a shift register that produces numbers that look random.
- **High-pass filter**: removes the constant part of a signal, which would otherwise pop.
