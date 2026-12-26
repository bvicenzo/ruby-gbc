# 34 — Save states

**Status:** done (2026-12-26)
**Depends on:** [24](24-dmg-performance-pass.md)
**Loop:** plan loop

## Goal

Save the whole machine at any moment and return to it, in numbered slots.

## In plain words

A photograph of the console. The battery of a cartridge keeps only what the game chose to save, in the places where the
game lets you. A state keeps everything: the memories, the registers, the dot that is being drawn, the note that sounds.
So you can go back to it whenever you like, in any game.

## Context

ruby-nes has it (its plan 35, and decisions 107 to 109 of its architecture), and the method is taken from there: Ruby's
own `Marshal` writes the parts of the console, without the ROM, after a header that says what the state is of. Three
things are not the same here:

- **Four parts of the Color call a block when a register changes**, and `Marshal` cannot write a block.
- **Some cartridges have a clock**, which goes on while the state lies on the disk.
- **There are two consoles in three modes**, and a boot ROM that may still be running.

## Scope

In: capture, restore, ten slots for each game, the keys of the window.
Out: rewind (backlog), compatibility between versions, the pictures of the slots (plan 37).

## Design notes

- `Console#snapshot` gives the state as bytes, and `Console#restore` takes it back. The console stays the same object,
  so the window, the driver and the keeper of the battery do not notice; its parts are replaced.
- `Saves::StateFormat` puts the header before the snapshot: a mark, the version of the form, which console it is, the
  SHA-256 of the ROM, a fingerprint of the code, and when it was saved. All of it is checked before `Marshal.load` runs,
  and only files of the user's own folder are read.
- The **fingerprint** is a SHA-256 of the names of the classes and variables of the console (`Saves::Shape`), and of the
  constants of the core (`Saves::ConstantsDigest`). A change of the code that touches neither keeps the old
  states good, but each release has another `VERSION`, which is a constant too.

## Tasks

- [x] The parts of the Color with no blocks
- [x] Capture and restore, in the three modes
- [x] The file and its header
- [x] The clock of the cartridge
- [x] Slots and keys

## Acceptance criteria

- [x] Restoring and playing 600 frames gives the digest of the run that was never interrupted, on both models.
- [x] A state of another game, of another console, or of another version, is refused with a sentence, and the game goes
      on.
- [x] A game is as fast after a state is loaded as before: 1% slower, which is noise, once YJIT compiled again what it
  needs, in the first seconds.

## What was done

- `Console#snapshot` and `#restore`, and four small classes of the Color in the place of blocks.
- `Saves::StateFormat`, `StateFiles` and `StateSlots`: the header, the files and what the keys ask for.
- The clock of the cartridge and the file of the save follow a state that is loaded. The independent review found two
  mistakes there, corrected with specs: a state saved in a pause lost the time of the pause, and closing soon after a
  load could leave the old save in the file.
- Not done by hand yet: the manual test below, with the keys in a real window.

## Decisions

The user said to go on up to M9 with no approval of each decision, so these are the recommended answers.

1. **`Marshal`, as in ruby-nes.** The parts hold plain values and arrays, so it writes them whole. A form of our own
   would need code in every part, and a mistake in one would show only in some game.
2. **What changes with a register of the Color is a class, and not a block.** The bank registers and the two palette
   memories get subclasses that say whom they tell. `Marshal` can write those, and they are as short as the blocks were.
3. **The ROM stays out**, because it is large, never changes and belongs to somebody. The mapper lets go of it while the
   state is written, and receives it again.
4. **The clock of the cartridge goes on.** The state has the time at which it was saved, and what passed since then is
   given to the clock when it is loaded, as when a game is closed and opened. If the clock went back with the rest, it
   would stay late in the save for ever.
5. **The battery follows the state.** The RAM of the cartridge is part of the photograph, so what the game had saved
   after it is lost, in the file of the save too, some seconds later. Leaving the RAM out would give the game a memory
   that it does not expect.
6. **Nothing is saved while the boot ROM runs.** The console is not the game's yet. A state can be loaded then.
7. **Ten slots, with F5 to save, F7 to load, F6 and F8 to choose**, as in ruby-nes. A game starts in the slot that was
   written last, so F7 goes on from where one was. A save takes the place of the older one with no question.
8. **The files are `states/<name of the ROM>/<slot>.state`**, beside the folder of the saves.
9. **The program builds a console before the one that plays.** A game was 18% to 26% slower after a load, because Ruby
   keeps the objects of a first console in another way
   ([benchmarks](../docs/benchmarks.md#after-a-state-is-loaded-plan-34)).
   The fingerprint needs a console of its own anyway, so it comes first.
10. **The messages are on the screen**, for two seconds, below the frames per second. Who plays does not look at the
    terminal.
11. **The colours chosen with `--palette` are part of the state.** Who loads a state that had others sees those.

## From ruby-nes

The method of `Shape`, `ConstantsDigest` and the header, the ten slots and the keys. What is not the same: here the
console lets go of the ROM by itself, with no code in the mappers for `Marshal`; the header says which console it is;
the clock goes on; and the messages come from an object that needs no window. There is no picture beside each state.

## References

- ruby-nes' plan 35 and `docs/architecture.md` decisions 107 to 109
- [`Marshal`](https://docs.ruby-lang.org/en/master/Marshal.html)

## Manual test

1. Press F5 in a game, play on, press F7. Expected: you are back where you pressed F5.
2. Press F8 and then F7. Expected: the window says that the slot is empty, and the game goes on.
3. Close the window, start the game again and press F7. Expected: you are where you pressed F5.

## Jargon

- **State**: everything that the console has at one moment, written in a file.
- **Slot**: a numbered place for a saved state.
- **Fingerprint**: a short number computed from something long, which changes when that thing changes.
