# 43 — Look of the menus

**Status:** done (2026-12-26)
**Depends on:** [42](42-full-screen.md)
**Loop:** plan loop

## Goal

The list of the games and the menus look like those of ruby-nes, which the user knows and prefers.

## In plain words

Our menus were drawn on a picture as small as the screen of the Game Boy, where a row has room for 20 letters. So the
list had only 6 games, with short names that are hard to recognise. Now the menus have a picture of their own, twice as
wide and twice as high. The letters are smaller, and there is room for the game that plays by itself in the middle, for
the names of the files and for 10 games.

## Context

- [Plan 36](36-rom-browser.md) made the list, and put the details beside a preview at half its size. The user asked why
  it was not like that of ruby-nes, and approved this change on 2026-12-26.
- ruby-nes draws its menus on 256 × 240 pixels, the picture of the NES: 32 letters in a row. Its list has the preview in
  the middle, the tags of the file below it, and 10 names, each with a heart for a save and a star for a state.

## Scope

In: the picture of the menus, the list, the choice of a slot, the settings, the controls, the box of the menu.
Out: what the menus do, and how they are driven.

## Tasks

- [x] A picture of 320 × 288 for the menus, which the window draws in the same place as that of a game
- [x] The list, with the names of the files
- [x] The menu, the slots, the settings and the controls

## Acceptance criteria

- [x] The list has the preview in the middle, 10 games by the names of their files, and the marks in each row.
- [x] The picture of a paused game is still seen behind the menu, whole.
- [x] The user likes it.

## What was done

- `Screens::Canvas` with twice the size of the console, `Screens::Zoom` for the game behind a menu, and
  `Window::Texture`, of which the window has one for the game and one for the menus.
- `Browser::RomName`, which takes the name and the tags from the name of the file, and the new list.
- The menu, the slots, the settings and the controls in the same look.
- The independent review found that two long names could look the same, and that the menu opened slowly. Both are
  corrected.

## Decisions

1. **The picture of a menu has 320 × 288 pixels, twice that of the console in each direction.** With the 256 × 240 of
   ruby-nes the shape would be another, and the picture would jump when a menu opens. With the double, a preview has its
   true size, and a paused game is behind the menu with each pixel as four.
2. **A game has the name of its file, without what is in brackets**, such as `(USA)`, which goes below the preview. The
   title in the cartridge has at most 16 letters and is often an abbreviation: `PM_CRYSTAL`.
3. **For which console a game is** is said below the preview, for the one in focus. ruby-nes has nothing like that,
   because it has only one console.
4. **The entries of the controls all fit now**, so the list of a menu does not scroll any more, and that code is gone.

5. **A name that does not fit in its row loses its middle**, and not its end, where the games of a series differ.

## Known gaps

- A name in Japanese has only question marks, because the font has no such letters. The title in the cartridge, which
  can be written, would be a way out.
- With a window of an odd size, such as 3 times the console, the letters of the menus have pixels of two sizes, and at 1
  they cannot be read. The default is 4. The README says so too.

## Manual test

1. `bundle exec exe/ruby-gbc` shows the list. Rest on a game: it plays in the middle, at its true size.
2. A game with a save has a heart in its row, and one with a state has a star.
3. Start a game, and press L and R together. The game is seen, darker, behind the menu.
4. Open LOAD STATE, SETTINGS and CONTROLS, and go back with B.

## Jargon

- **Preview:** the game in focus, playing by itself with no sound.
- **Tag:** what the name of a file says in brackets about the version of the game, such as the region.
- **Slot:** one of the ten places where the state of a game can be saved.
