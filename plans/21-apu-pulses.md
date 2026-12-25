# 21 — APU: pulse channels

**Status:** in progress (base BASE)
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

In: `Apu`, `Apu::Sequencer`, `Apu::Pulse`, `Apu::LengthCounter`, `Apu::Envelope`, `Apu::Sweep`, panning and volume,
samples in a buffer.
Out: wave and noise (plan 22), the sound card (plan 23), the CGB's differences (plan 31).

## Design notes

- The APU catches up on register accesses, on writes to DIV and at the end of a frame.
- Each channel says for how many dots its output stays still. The APU adds level times duration, which gives an average
  per sample at once.
- A write to DIV can clock the sequencer, so `SystemCounter` tells the APU, as it tells the timer and the serial port.

## Tasks

- [ ] The sequencer from DIV, power off and on
- [ ] Length, envelope and sweep, each with its oddities
- [ ] The pulse channels and triggers
- [ ] Stereo mixing of two channels into samples

## Acceptance criteria

- [ ] Blargg's `dmg_sound` singles 01 to 08 pass for what these channels cover; each one that waits for plan 22 is
  listed.
- [ ] A test tone has the documented frequency.
- [ ] The cost per frame is measured and recorded.

## Decisions

1. **A sample is the average of the sound during its time**, and not the level at one point. It costs little, because the
   work is done when a level changes and not once for each sample, and very high notes do not turn into false low ones.
2. **There are 48 000 samples a second**, which is what every sound card takes.
3. **A channel at volume 0 does not play its steps**: its place in the wave is computed when it is needed.
4. **The sound starts where the boot ROM leaves it**, and not from the beginning: Gambatte has ROMs that depend on it.
5. **Writing a volume during a note follows the rules of [Audio details](https://gbdev.io/pandocs/Audio_details.html)**
   ("zombie mode"), which are right for every console only when the volume goes up by 1.

## References

[Audio overview](https://gbdev.io/pandocs/Audio.html), [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html),
[Audio details](https://gbdev.io/pandocs/Audio_details.html)

## Manual test

1. Run `bundle exec rake test_roms:report`. Expected: the sound table with the singles passing.

## Jargon

- **Envelope**: the automatic change of volume over time.
- **Trigger**: starting a note.
