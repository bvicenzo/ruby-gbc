# 21 — APU: pulse channels

**Status:** in progress (base 8c81854)
**Depends on:** [13](13-sprites-and-oam-dma.md)
**Loop:** plan loop, correctness loop

## Goal

The sound hardware's frame and its first two channels: DIV-APU, lengths, envelopes, sweep, triggers, and stereo samples.

## In plain words

The console has four small instruments. This plan builds the clock that drives them and the first two, which make the
beeps of most melodies.

## Context

- Registers: [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html). The clock at 512 Hz from bit 4 of DIV,
  the converters and the many oddities: [Audio details](https://gbdev.io/pandocs/Audio_details.html).
- The APU raises no interrupt, so nothing forces it to run early ([`docs/architecture.md`](../docs/architecture.md), §
  Components).
- Muted channels and very short periods must not cut its runs ([inherited findings](../docs/inherited-findings.md)).

## Scope

In: `Apu`, `Apu::Sequencer`, `Apu::Pulse`, `Apu::SweptPulse`, `Apu::LengthCounter`, `Apu::Envelope`, `Apu::Sweep`,
panning and volume, samples in a buffer.
Out: wave and noise (plan 22), the sound card (plan 23), the CGB's differences (plan 31).

## Design notes

- The APU catches up on register accesses, on writes to DIV and at the end of a frame.
- A channel tells the mixer each change of its level. `Apu::SampleBuffer` turns the changes into an average per sample.
- A write to DIV can clock the sequencer, so `SystemCounter` tells the APU, as it tells the timer and the serial port.

## Tasks

- [x] The sequencer from DIV, power off and on
- [x] Length, envelope and sweep, each with its oddities
- [x] The pulse channels and triggers
- [x] Stereo mixing of two channels into samples

## Acceptance criteria

- [x] Blargg's `dmg_sound` singles 01 to 08 pass for what these channels cover; each one that waits for plan 22 is
  listed.
- [x] A test tone has the documented frequency.
- [x] The cost per frame is measured and recorded.

## Decisions

1. **A sample is the average of the sound during its time**, and not the level at one point. It costs little, because
   the work is done when a level changes and not once for each sample, and very high notes do not turn into false low
   ones.
2. **There are 48 000 samples a second**, which is what every sound card takes.
3. **A channel at volume 0 does not play its steps**: its place in the wave is computed when it is needed.
4. **The sound starts where the boot ROM leaves it**, and not from the beginning: Gambatte has ROMs that depend on it.
5. **Writing a volume during a note follows the rules of [Audio details](https://gbdev.io/pandocs/Audio_details.html)**
   ("zombie mode"), which are right for every console only when the volume goes up by 1.
6. **The wave of a channel goes on after its note ends**, until its converter loses its power. Pan Docs does not say it;
   SameBoy does, from the measurement of one DMG. No test ROM that we have judges it, and it costs nothing.

## What was done

- Of Blargg's singles 01 to 08, **04, 05, 06 and 07 pass**. **01, 02, 03 and 08 wait for plan 22**: 01 needs the wave
  RAM, and the others go through the four channels, and stop at the third.
- Gambatte's `sound` folder was not in the plan. Its 113 ROMs about these two channels hear or read what a DMG does, and
  112 pass. They decided what the documents do not say: a note reloads its envelope and its sweep a machine cycle after
  the write, a new duty waits for the next step of the wave, and where the boot ROM leaves the sound.
- A note of period `$700` sounds at 512 Hz, counted in the samples of a second.
- Cost: 1% to 4% of the frames a second, with YJIT ([benchmarks](../docs/benchmarks.md)).

## References

[Audio overview](https://gbdev.io/pandocs/Audio.html), [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html),
[Audio details](https://gbdev.io/pandocs/Audio_details.html)

## Manual test

1. Run `bundle exec rake test_roms:report`. Expected: in the table, the line "Gambatte, `sound`"
   with 124 that pass, and "Blargg, `dmg_sound`" with 4.

## Jargon

- **Envelope**: the automatic change of volume over time.
- **Trigger**: starting a note.
