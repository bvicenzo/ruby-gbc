# 36 — ROM browser

**Status:** done (2026-12-26)
**Depends on:** [20](20-battery-saves.md), [35](35-gamepad.md)
**Loop:** plan loop

## Goal

`ruby-gbc` with no ROM opens a list of the games in a folder, driven by keyboard or gamepad.

## In plain words

A menu to choose the game, like a console's.

## Context

ruby-nes' plan 37 settled the screens, the previews and one window for the whole session. What is not the same here:

- **The screen has 20 × 18 letters**, and not 32 × 30, so there is no room for long names.
- **The cartridge says its own title**, of up to 16 letters. A cartridge of the NES has none.
- **There are two consoles.** A second game that plays on the other one, in the same process, is 20% to 38% slower than
  alone, because the JIT then has two kinds of parts to deal with. That is still 380 frames a second or more, six times
  what a game needs ([benchmarks](../docs/benchmarks.md#a-second-game-in-the-same-window-plan-36)).

## Scope

In: the list, a picture of each game that moves, starting a game and coming back.
Out: menus inside a game, and leaving a game with the gamepad (plan 37).

## Design notes

- `Frontends::Screens` has what a menu draws with and is driven by: the letters, the canvas, the colours, the cursor and
  the presses of the buttons. The screens are drawn at 160 × 144 in the frame buffer's own format, so they use the same
  path as a game, and the specs need no window.
- `Frontends::Browser` has the list, its screen and the previews.
- `CommandLine::Game` is a ROM with the options of the command line, and `CommandLine::GameInWindow` plays one, so the
  command that plays one game and the browser share both.

## Tasks

- [x] The list and its font
- [x] Previews
- [x] One window for the session

## Acceptance criteria

- [x] Choosing, playing and returning work without a terminal.

## What was done

- `Frontends::Browser`: the list of the games of a folder, and the previews that play beside it, kept for the next time.
- `Frontends::Screens`: the font, the canvas and the cursor that every menu uses.
- One window for the whole session, and `roms_directory` in the config file.
- The user chose games in the list and played them. They would rather have the look of ruby-nes, which a plan of its own
  brings.

## Decisions

The user said to go on up to M9 with no approval of each decision, so these are the recommended answers.

1. **There are previews, as in ruby-nes.** When the cursor rests on a game, the game itself plays beside the list, with
   no sound and no save. The first time it starts from the beginning, until its picture moves; that moment is kept as a
   state, and from then on the preview starts there.
2. **The list has the titles of the cartridges**, because the whole names of the files do not fit: three games of the
   same series would all read "LEGEND OF ZELDA, ". A game with no title, or that we cannot read, has the name of its
   file, and the file of the one in focus is always below its picture.
3. **What we cannot play stays in the list**, and the reason is where the picture would be. A file that disappears from
   a list with no word is harder to understand.
4. **The folder** is that of the command line, or `roms_directory` of the config file, or `roms`, here.
5. **Escape goes up one level**: from a game to the list, and from the list out. Closing the window always ends it.
6. **The options of the command line are for every game** that is started from the list.
7. **Nothing is loaded while the cursor runs.** To prepare a preview takes about a tenth of a second, so it waits until
   the cursor rests for a third of a second.
8. **A kept preview is of one ROM, on one console, with one palette**, because all three change what it shows.
9. **A button that is held when the list comes back does nothing**, until it is pressed again. A direction goes on
   moving the cursor after a third of a second, as always.

## From ruby-nes

The font, the canvas, the cursor, the repetition of a direction that is held, the previews and how they find the picture
that moves. What is not the same: the layout, the titles, and one class less, because here the preview is the one that
finds out what is wrong with a ROM.

## References

- ruby-nes' plan 37
- [The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html)

## Manual test

1. Run `bundle exec exe/ruby-gbc`. Expected: the list of the games in `roms`.
2. Rest on a game. Expected: it plays beside the list, with no sound.
3. Choose it with A, play, and press Escape. Expected: the list again, on that game. Escape once more ends the program.
   Since plan 37, Escape opens a menu, with BACK TO LIST and QUIT.

## Jargon

- **Preview**: a small picture of a game before it is chosen.
