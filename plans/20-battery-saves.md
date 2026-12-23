# 20 — Battery saves

**Status:** pending
**Depends on:** [18](18-raylib-window-and-cli.md)
**Loop:** plan loop

## Goal

Keep a cartridge's RAM in a file, so that a game saved inside the game is there the next time.

## In plain words

Old cartridges had a small battery that kept their memory alive. Our battery is a file next to your other data.

## Context

- Which cartridge types have a battery: [The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html). RAM
  must be enabled to be written: [MBC1](https://gbdev.io/pandocs/MBC1.html).
- ruby-nes' plan 34 settled atomic writes, wrong sizes and write failures. None of that depends on the console.

## Scope

In: `Saves::BatteryRam`, its directory, periodic and final writes.
Out: the clock's data (plan 30, which extends the file), save states (plan 34).

## Design notes

- One file per game, named after the ROM file, with the raw RAM, which other emulators also read.
- A file of the wrong size stops the run before the window opens. Writes go to a temporary file and are renamed.
- It writes when the RAM changed and the game disabled it, and at the end; never in the middle of a frame.

## Tasks

- [ ] Load, write and the rules above
- [ ] The headless option to use a save, off by default
- [ ] The README's section on saves

## Acceptance criteria

- [ ] Pokémon Red saves, the window closes, and the game continues from there. **Milestone M5.**
- [ ] Killing the process during a write leaves the old save or the new one, never half of one.

## Open decisions

1. The directory. Recommendation: `$XDG_DATA_HOME/ruby-gbc/saves`.

## References

[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html), [MBCs](https://gbdev.io/pandocs/MBCs.html),
ruby-nes' plan 34

## Manual test

1. Play Pokémon Red until you can save, save, and close the window.
2. Open it again. Expected: "Continue" is offered, and you are where you were.

## Jargon

- **Atomic write**: one that either happens whole or not at all.
