# 23 — Audio output

**Status:** pending
**Depends on:** [18](18-raylib-window-and-cli.md), [22](22-apu-wave-noise-mixer.md)
**Loop:** plan loop

## Goal

Sound in the window without crackles, with the game paced by the audio, and WAV files from the headless frontend.

## In plain words

The sound card asks for samples at a fixed rhythm. If we follow that rhythm, picture and sound stay together and nothing
crackles.

## Context

- A frame is about 803.6 samples at 48 000 Hz, not a whole number.
- raylib paced by the audio, and the 15 ms request to PulseAudio or PipeWire:
  [inherited findings](../docs/inherited-findings.md).

## Scope

In: `Audio::Resampler`, the stream in `Frontends::Window`, pacing, mute, WAV output.
Out: a volume on screen (plan 37).

## Design notes

- The fraction of a sample left at the end of a frame carries over, so the average rate is exact.
- The queue is kept short and measured; an underrun is counted and shown, not hidden.
- Without a sound device the window falls back to plan 18's pacing.

## Tasks

- [ ] Chunks per frame and the stream
- [ ] Pacing and the latency request
- [ ] WAV output
- [ ] Mute, and silence while paused

## Acceptance criteria

- [ ] Ten minutes of a reference game with no underrun, if the machine reaches real time; otherwise the count is
  recorded for plan 24.
- [ ] The WAV of a run has the same digest as the samples played.
- [ ] Works with PipeWire and with PulseAudio.

## Open decisions

1. The length of the queue. Recommendation: start from ruby-nes' and measure.

## References

[inherited findings](../docs/inherited-findings.md), ruby-nes' plans 24 and 39

## Manual test

1. Play a game for five minutes with sound. Expected: no crackle and no drift.
2. Run the headless command with `--wav tmp/sound.wav` and listen. Expected: the same music.

## Jargon

- **Underrun**: the card ran out of samples, which is heard as a crackle.
- **Latency**: the delay between producing a sound and hearing it.
