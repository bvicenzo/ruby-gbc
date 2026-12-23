# 34 — Save states

**Status:** pending
**Depends on:** [24](24-dmg-performance-pass.md)
**Loop:** plan loop

## Goal

Save the whole machine at any moment and return to it, in numbered slots.

## In plain words

A photograph of the console's memory. You can go back to it whenever you like, in any game.

## Context

ruby-nes' plan 35: the components serialised without the ROM, and a header with the ROM's checksum and a fingerprint of
the code, checked before loading.

## Scope

In: capture, restore, slots, hotkeys.
Out: rewind (backlog), compatibility between versions.

## Design notes

Components hold plain values and arrays, so nothing special is needed if the core keeps to that. `Marshal.load` runs
only after the header is checked, and only on the user's own files.

## Tasks

- [ ] Capture and restore of both models
- [ ] The file and its header
- [ ] Slots and hotkeys

## Acceptance criteria

- [ ] Restoring and playing 600 frames gives the digest of the run that was never interrupted.
- [ ] A state of another game, or of another version, is refused with a sentence.

## Open decisions

None yet.

## References

ruby-nes' plan 35 and `docs/architecture.md` decisions 107 to 109

## Manual test

1. Press F5 in a game, play on, press F7. Expected: you are back where you pressed F5.

## Jargon

- **Slot**: a numbered place for a saved state.
