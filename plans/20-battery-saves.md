# 20 — Battery saves

**Status:** in progress (base 549a2ae)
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

In: `Saves::BatteryKeeper`, `Saves::BatteryFile`, their directory, periodic and final writes.
Out: the clock's data (plan 30, which extends the file), save states (plan 34).

## Design notes

- One file per game, named after the ROM file, with the raw RAM, which other emulators also read.
- A file of the wrong size stops the run before the window opens. Writes go to a temporary file and are renamed.
- It writes when the RAM changed and has been still for a second (decision 2), and at the end; never in the middle of a
  frame.

## Tasks

- [x] Load, write and the rules above
- [x] The headless option to use a save, off by default
- [x] The README's section on saves

## Acceptance criteria

- [x] Pokémon Red saves, the window closes, and the game continues from there. **Milestone M5.**
- [x] Killing the process during a write leaves the old save or the new one, never half of one.

## Decisions

1. **The directory is `$XDG_DATA_HOME/ruby-gbc/saves`**, or `~/.local/share/ruby-gbc/saves` when that is missing, empty
   or a relative path, as the [specification](https://specifications.freedesktop.org/basedir/latest/) says.
2. **The RAM is written when it changed and is then the same for a second**, and not when the game disables it. A game
   may never disable its RAM, and one that uses it as work memory does so many times a second. If it changes at every
   second, it is written every 10 seconds all the same, so that whatever ends the program costs no more than that. What
   is written at the end is the RAM at that moment, even in the middle of a save of the game, as when somebody turns the
   console off. While the game is paused nothing is written.
3. **A disk that cannot be written does not end the game.** It says so once, and tries again. At the end of the game the
   same thing is an error, and so it is before the game starts, when nothing was played yet.
4. **`run --save FILE` names a file, and there is no save without it**, so that a run is always the same. With a
   cartridge that has no battery it is an error, and not a file that never appears.
5. **A save that is a link to another file stays one**: the other file is written. If that is not there, the game does
   not start, because the save may be on a disk that is not connected.
6. **No file appears until the game changes its RAM.**

## What was done

- `Mappers::BatteryRam` gives a copy of the RAM and takes one back; `Console` passes both on. `Ruby::Gbc::Saves` has the
  directory, the file and the keeper, and `Frontends::Driver` tells a follower of each frame.
- Pokémon Red saved inside the game in one run, and `CONTINUE` in another led to the same room.
- A program that wrote saves without pause was killed 30 times with `kill -9`, and the save was whole each time. Such a
  kill may leave a temporary file beside the save; nothing reads it.
- **Review:** it found ways to lose a save, now closed: a RAM that never rests was not written during the game, a link to
  a missing file was replaced, every save became private to the user, and a folder that nobody can write was found only at
  the end. Also applied: the JIT is chosen before the window opens, the messages name the save, and two behaviours have
  specs. Declined: writing at a pause, and refusing a home folder with a relative path.

## References

[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html), [MBCs](https://gbdev.io/pandocs/MBCs.html),
ruby-nes' plan 34,
[XDG Base Directory](https://specifications.freedesktop.org/basedir/latest/)

## Manual test

1. Play Pokémon Red until you can save, save, and close the window.
2. Open it again. Expected: "Continue" is offered, and you are where you were.

## Jargon

- **Atomic write**: one that either happens whole or not at all.
