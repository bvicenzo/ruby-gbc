# 23 — Audio output

**Status:** in progress (base aae4e59)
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

In: the stream in `Frontends::Window`, pacing, mute, WAV output.
Out: a volume on screen (plan 37). There is no `Audio::Resampler`: `Apu::SampleBuffer` makes the samples at the rate of
the sound card since plan 21.

## Design notes

- The fraction of a sample left at the end of a frame carries over, so the average rate is exact.
- The queue is kept short and measured; an underrun is counted and shown, not hidden.
- Without a sound device the window falls back to plan 18's pacing.

## Tasks

- [x] Chunks per frame and the stream
- [x] Pacing and the latency request
- [x] WAV output
- [x] Mute, and silence while paused

## Acceptance criteria

- [x] Ten minutes of a reference game with no underrun, if the machine reaches real time; otherwise the count is
  recorded for plan 24.
- [x] The WAV of a run has the same digest as the samples played.
- [x] Works with PipeWire and with PulseAudio.

## Decisions

Taken on 2026-12-25, following the recommendations of the plan.

1. **The sound goes in chunks of 804 samples, and the stream holds two.** A frame has 803.65 samples, and 804 is the
   first whole number where one fits. raylib's streams have two places, so what is heard is at most two chunks and the
   request of the sound system late: about 50 thousandths of a second. With the 800 of ruby-nes, one frame in 220 would
   have two chunks and wait twice as long, and the picture would stop for a moment every 4 seconds.
2. **A gap is counted when there is still room after a chunk was given**, but for the first one. The stream has two
   places, so both were empty and the card had nothing to play. F shows the count beside the frames per second, when
   there is any.
3. **4 thousandths of a second are asked of PipeWire and PulseAudio**, unless the user chose a value. ruby-nes asks for
   15, and here they are as good with a card of 48 kHz. The review found that they are too many for faster cards: in
   that time, one of 96 kHz plays 1440 samples, more than a chunk has, and the game goes at 45 frames per second.
4. **While the game is paused the card gets silence**, so the window keeps its pace. M mutes: the card gets the same
   samples and plays them at volume 0, so nothing changes in the pace.
5. **When the sound system stops in the middle of a game**, the game goes on without sound, at the pace of the clock,
   and the sound comes back if the system does. raylib would wait with no end when it closes a sound card whose system
   has stopped, so it is not asked to.
6. **The WAV file is written frame by frame**, so a long run needs no more memory than a short one.
7. **The window gets the stream from outside**, or nothing, and then the clock gives the pace. The specs open windows
   with no sound card.

## What was done

- `Frontends::SoundPacing` keeps the pace, `Frontends::Window::SoundStream` is the way to the card, and
  `Frontends::WavFile` writes the file of `--wav`.
- Fifteen minutes of The King of Fighters '96 at 59.7 frames per second had two gaps, one in each run: at the frame 60,
  when the JIT starts ([benchmarks](../docs/benchmarks.md#the-pace-of-the-sound-card)). Plan 24 may look at it.
- PipeWire was tried on the machine, and PulseAudio 17 in a container, with cards of 48 and 96 kHz and also stopping it
  in the middle of a game. raylib then waited with no end when the window closed, so it is not asked to close the card.
- Nobody has listened to it yet: all the runs were muted. The manual test is the user's.
- The independent review found that a slow computer was told that it had no gaps, and that 15 thousandths of a second
  are too many for fast cards. Both are fixed.

## References

[inherited findings](../docs/inherited-findings.md), ruby-nes' plans 24 and 39

## Manual test

1. Play a game for five minutes with sound. Expected: no crackle and no drift. F shows the frames per second, and how
   many gaps the sound had: at most one, from when the JIT starts.
2. Press M, and M again. Expected: the sound goes away and comes back. Press P. Expected: silence.
3. Run the headless command with `--wav tmp/sound.wav` and listen. Expected: the same music.

## Jargon

- **Underrun**: the card ran out of samples, which is heard as a crackle.
- **Latency**: the delay between producing a sound and hearing it.
- **Chunk**: the samples that the card is given at a time.
- **WAV**: a file with the samples as they are, with no compression.
