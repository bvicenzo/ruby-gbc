# 18 — Window and command line

**Status:** pending
**Depends on:** [16](16-headless-frontend.md), [17](17-mbc3-and-mbc5.md)
**Loop:** plan loop

## Goal

Play a DMG game in a window with the keyboard, without sound: the first playable game.

## In plain words

At last a window. We draw the picture with the graphics card, read the keyboard, and keep the game at its real pace.
There is no sound yet, and the game may still be slower than the real console.

## Context

- raylib was chosen in ruby-nes: it installs with the bundle and tied with SDL3 on speed. The frame is uploaded with
  `put_array_of_uint16` and the colours are converted on the GPU ([inherited findings](../docs/inherited-findings.md)).
- The real pace is 59.73 frames per second ([Specifications](https://gbdev.io/pandocs/Specifications.html)), which is
  not the 60 Hz of most monitors.

## Scope

In: `Frontends::Raylib`, the keyboard, the scale, pause and screenshot keys, pacing without audio, `exe/ruby-gbc <rom>`,
a CI job that opens a window under a virtual display.
Out: sound (plan 23), gamepads (plan 35), menus (plans 36 and 37).

## Design notes

- The frame buffer's 15-bit colours go up as 16-bit integers, and a fragment shader splits them into channels
  (architecture decision 13).
- The scale is a whole number by default, so pixels stay square and equal.
- Pacing sleeps until the time of the next frame, computed from the start of the run so that rounding does not add up.
  Plan 23 replaces it with pacing by the audio.
- Keys follow physical position where raylib allows, and are listed by `--help`.
- Nothing here is specific to one desktop: it must work on GNOME, KDE and Hyprland, under Wayland and X11.

## Tasks

- [ ] Add `raylib-bindings` and the window's lifecycle
- [ ] Upload, shader and scale
- [ ] Keyboard to buttons, opposite directions filtered
- [ ] Pacing, pause, screenshot, a frame rate display
- [ ] The CI job, with the picture compared to the headless one

## Acceptance criteria

- [ ] One DMG reference game plays with the keyboard from its title into the game. **Milestone M4.**
- [ ] The picture in the window equals the headless frame, pixel by pixel, at scale 1.
- [ ] Closing the window, Escape and an error all leave the terminal clean.
- [ ] The frame rate reached is recorded, whatever it is.

## Open decisions

1. Default keys. Recommendation: arrows, X for A, Z for B, Enter for Start, Right Shift for Select.
2. Default scale. Recommendation: 4, or less if the monitor is too small.

## References

[`docs/architecture.md`](../docs/architecture.md), [inherited findings](../docs/inherited-findings.md),
[raylib-bindings](https://github.com/vaiorabbit/raylib-bindings), ruby-nes' plans 17, 18 and 32

## Manual test

1. Run `bundle exec exe/ruby-gbc roms/<game>`. Expected: a window with the game's opening.
2. Press Start and play for a minute. Expected: every button answers.
3. Press P twice. Expected: the game stops and goes on.
4. Close the window. Expected: the prompt is back, with no error.

## Jargon

- **Shader**: a small program that the graphics card runs for each pixel.
- **Pacing**: keeping the game at the console's speed.
