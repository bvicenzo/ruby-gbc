# 16 — Headless frontend

**Status:** in progress (base 45187e1)
**Depends on:** [13](13-sprites-and-oam-dma.md), [15](15-joypad.md)
**Loop:** plan loop

## Goal

Run a ROM from the command line with no window: a number of frames, an optional input script, pictures saved as PNG, and
a digest of the run.

## In plain words

Before opening a window we make the emulator usable by tests and scripts: "play 300 frames of this ROM and save the last
picture". It also defines what any frontend, the window included, must do.

## Context

- ruby-nes keeps frontends outside the core, behind one small interface (its plan 16). That does not depend on the
  console, so it is reused.
- The frame buffer contract is in [`docs/architecture.md`](../docs/architecture.md), § Rendering.

## Scope

In: `Frontends::Headless`, the frontend interface, `exe/ruby-gbc run`, the PNG writer, the digest of the frames, the
options `--model` and `--jit`.
Out: the window (plan 18), sound of any kind (plan 23).

## Design notes

- A frontend answers `closed?`, `buttons` and `present(frame_buffer)`. A `Frontends::Driver` runs the frames and calls
  them. What takes the sound comes with the sound, in plan 23.
- The digest is SHA-256 over **every** frame's pixels in order (architecture decision 18), so a difference in a frame in
  the middle is not lost. Each colour counts as two bytes, the low one first, on every machine.
- The PNG writer is shipped, unlike `chunky_png`, which only the tests use: users can save pictures. It is small and
  needs only Ruby's `zlib`, so the emulator gains no runtime dependency.
- `--model dmg|cgb` chooses the console. `cgb` says that it is not emulated yet. Plan 25 brings it, and with it the choice
  made from the header; until then every ROM runs on the DMG, as a real one would do with it.
- Whoever starts the emulator turns YJIT on, after some interpreted frames, and not with `--yjit`: plan 09 found the CPU
  three times slower when the JIT is on from the start ([benchmarks](../docs/benchmarks.md#the-jit-starts-late)). Ten
  frames were enough for the CPU alone.

## Tasks

- [x] The interface, `Driver` and `Frontends::Headless`
- [x] The PNG writer, checked by reading its files back with `chunky_png`
- [x] The frame digest
- [x] `exe/ruby-gbc run`: options, errors as sentences, exit codes

## Acceptance criteria

- [x] Two runs of the same ROM and script print the same digest, with and without a JIT.
- [x] Changing one pixel of one frame in the middle changes the digest.
- [x] A bad path, a bad option and a ROM that is not one each give a sentence and a non-zero exit code.

## Decisions

1. **`ruby-gbc run <rom>` plays with no window**, and `ruby-gbc <rom>` will open one, in plan 18.
2. **The `Driver` turns the JIT on after 60 frames**, one second of the game. `--jit yjit|zjit|none` chooses it, and YJIT
   is the default. A Ruby built without YJIT goes on with none, but one that lacks the JIT that was asked for, or that
   runs with another already, says so.
3. **The core does not know the frontends**, and neither do they join it: `lib/ruby/gbc.rb` loads none of them, and
   `lib/ruby/gbc/command_line.rb` loads those that it needs.
4. **Every failure ends in one sentence and the exit code 1**, and Ctrl+C in 130, as shells give it.

## What was done

- `ruby-gbc run` plays a ROM with no window, with the buttons of a script, and saves the last picture.
- The title screens of The King of Fighters '95 and '96 come out right, seen by eye. The two Pokémon games wait for their
  mapper, in plan 17, and the program says so.
- The benchmark of the CPU now uses `Frontends::Jit` instead of code of its own.

## References

[`docs/architecture.md`](../docs/architecture.md), ruby-nes' plan 16

## Manual test

1. Run `bundle exec exe/ruby-gbc run spec/fixtures/test_roms/dmg-acid2/dmg-acid2.gb --screenshot tmp/face.png`.
   Expected: a digest is printed and the picture shows the face.
2. Run it again. Expected: the same digest.

## Jargon

- **Headless**: with no window.
- **Digest**: a fingerprint of the whole run.
