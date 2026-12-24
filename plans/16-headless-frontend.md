# 16 — Headless frontend

**Status:** pending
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

In: `Frontends::Headless`, the frontend interface, `exe/ruby-gbc run`, the PNG writer, `Digest` of frames, the `--model`
option.
Out: the window (plan 18), WAV output (plan 23).

## Design notes

- A frontend answers `buttons`, `present(frame)`, `play(samples)` and `closed?`. A `Driver` runs the frames and calls
  them.
- The digest is SHA-256 over **every** frame's pixels in order (architecture decision 18), so a difference in a frame in
  the middle is not lost.
- The PNG writer is shipped, unlike `chunky_png`, which only the tests use: users can save pictures. It is small and
  needs only Ruby's `zlib`, so the emulator gains no runtime dependency.
- `--model dmg|cgb` overrides the choice made from the header. `cgb` says it is not available until plan 25.

- Whoever starts the emulator turns YJIT on, after some interpreted frames, and not with `--yjit`: plan 09 found the CPU
  three times slower when the JIT is on from the start ([benchmarks](../docs/benchmarks.md#the-jit-starts-late)). Ten
  frames were enough for the CPU alone.

## Tasks

- [ ] The interface, `Driver` and `Frontends::Headless`
- [ ] The PNG writer, checked by reading its files back with `chunky_png`
- [ ] The frame digest
- [ ] `exe/ruby-gbc run`: options, errors as sentences, exit codes

## Acceptance criteria

- [ ] Two runs of the same ROM and script print the same digest, with and without a JIT.
- [ ] Changing one pixel of one frame in the middle changes the digest.
- [ ] A bad path, a bad option and a ROM that is not one each give a sentence and a non-zero exit code.

## Open decisions

1. The command's shape: subcommands or options only. Recommendation: `ruby-gbc run <rom>` for headless and
   `ruby-gbc <rom>` for the window.
2. When the JIT starts, and how to ask for another one. Recommendation: the `Driver` turns YJIT on after 60 frames, one
   second of the game, and `--jit yjit|zjit|none` chooses. The digest cannot depend on it.

## References

[`docs/architecture.md`](../docs/architecture.md), ruby-nes' plan 16

## Manual test

1. Run `bundle exec exe/ruby-gbc run <dmg-acid2.gb> --frames 60 --screenshot tmp/face.png`. Expected: a digest is
   printed and the picture shows the face.
2. Run it again. Expected: the same digest.

## Jargon

- **Headless**: with no window.
- **Digest**: a fingerprint of the whole run.
