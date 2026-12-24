# 18 — Window and command line

**Status:** in progress (base b8194fa)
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

In: `Frontends::Window` (decision 3), the keyboard, the scale, pause and screenshot keys, pacing without audio, `exe/ruby-gbc <rom>`,
a CI job that opens a window under a virtual display.
Out: sound (plan 23), gamepads (plan 35), menus (plans 36 and 37).

## Design notes

- The frame buffer's 15-bit colours go up as 16-bit integers, and a fragment shader splits them into channels
  (architecture decision 13).
- The scale is a whole number, so pixels stay square and equal.
- Pacing sleeps until the time of the next frame, computed from the start of the run so that rounding does not add up.
  Plan 23 replaces it with pacing by the audio.
- Keys follow physical position where raylib allows, and are listed by `--help`.
- Nothing here is specific to one desktop: it must work on GNOME, KDE and Hyprland, under Wayland and X11.

## Tasks

- [x] Add `raylib-bindings` and the window's lifecycle
- [x] Upload, shader and scale
- [x] Keyboard to buttons, opposite directions filtered
- [x] Pacing, pause, screenshot, a frame rate display
- [x] The CI job, with the picture compared to the headless one

## Acceptance criteria

- [x] One DMG reference game plays with the keyboard from its title into the game. **Milestone M4.**
- [x] The picture in the window equals the headless frame, pixel by pixel, at scale 1.
- [x] Closing the window, Escape and an error all leave the terminal clean.
- [x] The frame rate reached is recorded, whatever it is.

## Decisions

1. **The keys** are the arrows, X for A, Z for B, Enter for Start and Right Shift for Select; P stops the game, S saves
   the picture, F shows the frames per second and Escape quits. They are places on the keyboard, as raylib sees them.
   Of two opposite directions held together, neither is: no document says what a console does. raylib looks at the
   keyboard once per frame, so a tap that starts and ends within one frame is lost.
2. **The scale is 4**, or the largest that fits the monitor. `--scale` chooses another, and the bars of the desktop are
   not counted in what fits.
3. **The class is `Frontends::Window`**, and not `Frontends::Raylib`, so that it is not confused with the gem's own
   `Raylib`. Its parts are in it: `Library`, `Picture` and `Scale`.
4. **A frontend also answers `paused?`.** While it is, `Frontends::Driver` hands it the same picture and runs nothing.
5. **The gem is in the `Gemfile`, in a group that is always installed**, so that `bundle install` is enough to play.
   In ruby-nes the group was optional. A missing gem, or a system that cannot open the library, ends in one sentence.
6. **The specs of the window have the tag `:window`** and run only with `WINDOW=1`, since they need a display. Their
   windows are hidden, and their keys are simulated inside raylib. A job of CI runs them on a display in memory.
7. **`ruby-gbc <rom>` plays in a window, and `ruby-gbc run <rom>` with none.** A ROM in a file called just `run` is
   `./run`.
8. **Pictures are saved in the current folder**, with the name of the ROM and the time, at the size of the console.
   raylib also saves the window by itself when F12 is pressed, and gives no way to turn that off.
9. **Two windows are opened, both hidden.** raylib knows the size of the monitor only while one is open, so the first is
   there to ask. The second has the right size from the start: changing the size of a window takes the system some time,
   and the first picture came out small.

## What was done

- `ruby-gbc <rom>` opens a window. `Frontends::Window` shows the picture and reads the keyboard; the parts that decide
  something (`Keyboard`, `FramePacing`, `FrameRate`, `Window::Scale`) need no window and have specs of their own.
- The 32768 colours that the console can show come out of the graphics card as they are in the PNG files.
- Milestone M4: through the real window class, hidden and with simulated keys, Pokémon Red was played from its title to
  the first room, and The King of Fighters '95 from its title through a fight. The speeds are in `docs/benchmarks.md`.
- `CommandLine::Command` has what `ruby-gbc <rom>` and `ruby-gbc run <rom>` have in common.

## References

[`docs/architecture.md`](../docs/architecture.md), [inherited findings](../docs/inherited-findings.md),
[raylib-bindings](https://github.com/vaiorabbit/raylib-bindings), ruby-nes' plans 17, 18 and 32

## Manual test

1. Run `bundle install`, and then `bundle exec exe/ruby-gbc roms/king-of-fighters-95.gb`. Expected: a window with the
   game's opening.
2. Press Start and play for a minute. Expected: every button answers.
3. Press P twice. Expected: the game stops and goes on.
4. Close the window. Expected: the prompt is back, with no error.

## Jargon

- **Shader**: a small program that the graphics card runs for each pixel.
- **Pacing**: keeping the game at the console's speed.
