# 22 — APU: wave, noise and mixer

**Status:** pending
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

In: `Apu::Wave`, `Apu::Noise`, `Apu::Converter`, `Apu::Mixer`, the filter.
Out: the CGB's differences (plan 31).

## Design notes

- The noise at its shortest periods changes too often for runs of its own; it advances many steps per run from a table,
  as ruby-nes does ([inherited findings](../docs/inherited-findings.md)).
- The filter runs per output sample, with its factor raised to the length of a sample once.

## Tasks

- [ ] The wave channel, its RAM and the DMG's oddities
- [ ] The noise channel
- [ ] Converters, mixer and filter

## Acceptance criteria

- [ ] `dmg_sound.gb` passes, all 12 parts.
- [ ] Mooneye's `boot_hwio-dmgABCmgb` and `bits/unused_hwio-GS` pass, now that every register exists.
- [ ] Digests of samples are part of the frame benchmark.

## Open decisions

None.

## References

[Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html),
[Audio details](https://gbdev.io/pandocs/Audio_details.html)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='blargg/dmg_sound/dmg_sound.gb'`. Expected: 01 to 12 "ok" and "Passed".

## Jargon

- **LFSR**: a shift register that produces numbers that look random.
- **High-pass filter**: removes the constant part of a signal, which would otherwise pop.
