# 33 — Optional boot ROMs

**Status:** pending
**Depends on:** [27](27-dmg-games-on-cgb.md)
**Loop:** plan loop

## Goal

Start through a boot ROM when the user has one, with the logo and the sound, using SameBoy's open ones.

## In plain words

Some people miss the falling logo. With this option the emulator runs a free version of the program that shows it.

## Context

- What the boot ROMs do and how they unmap themselves:
  [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html).
- [SameBoy's boot ROMs](https://github.com/LIJI32/SameBoy/tree/master/BootROMs) are under the Expat licence and need
  RGBDS to be built. Nintendo's are copyrighted and never committed.

## Scope

In: `--boot-rom`, the mapping and unmapping, instructions to build SameBoy's.
Out: shipping any boot ROM.

## Design notes

The Color starts with video RAM empty, though its boot ROM leaves tiles of the logo there (plan 25, decision 10). A real
boot ROM settles it.

A useful check: after SameBoy's boot ROM, the state should equal our documented post-boot state.

## Tasks

- [ ] The mapping over ROM and its register
- [ ] Power-on state before the boot ROM
- [ ] The comparison of states

## Acceptance criteria

- [ ] The logo appears and the game starts, on both models.
- [ ] The differences between the two states are listed and explained.

## Open decisions

None yet.

## References

[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)

## Manual test

1. Build SameBoy's boot ROMs as the README says and run a game with `--boot-rom <file>`. Expected: the logo, then the
   game.

## Jargon

- **Boot ROM**: the program inside the console that starts the cartridge.
