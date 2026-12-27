# 37 — Pause menu

**Status:** done (2026-12-26)
**Depends on:** [34](34-save-states.md), [36](36-rom-browser.md)
**Loop:** plan loop

## Goal

A menu over the paused game, for its states, to start it again, to go back to the list and to quit, that a gamepad can
open.

## In plain words

Until now a gamepad could start a game, but not leave it. With this menu, a whole session needs nothing but the gamepad.

## Context

ruby-nes' plan 38 settled this menu. The old plan 37 had the menus, the settings and the full screen in one, and said
that it should be split. It is now three:

- **37**, this one: the pause menu.
- [41](41-settings.md): the settings on the screen.
- [42](42-full-screen.md): the full screen, and keeping the monitor awake.

## Scope

In: the menu over a game and over the list, choosing a slot by its picture, starting the game again.
Out: everything that changes how the program works, which is plan 41.

## Design notes

- `Frontends::Pause` has the menu, the choice of a slot, and their pictures, with the parts of `Frontends::Screens`.
- `Frontends::Pausable` stands between the `Driver` and the window. While the menu is open it says that it is paused, so
  no frame of the game runs, and it shows the menu instead of the picture of the game. The driver and the console do not
  know that there is a menu.
- The gamepad has one more name, `both_triggers_1`, for L and R held together, as the sides of the stick are names.

## Tasks

- [x] The menu and its pictures
- [x] Choosing a slot by its picture
- [x] The menu over a game and over the list, from the keyboard and the gamepad

## Acceptance criteria

- [ ] A session from start to end with only the gamepad: choose a game, play, save a state, go back to it, go back to
  the list, and quit.

## What was done

- `Frontends::Pause`: the menu over a paused game, or over the list, and the choice of a slot by its picture.
- `Frontends::Pausable`: a game with that menu, which the driver and the console know nothing about.
- The user opened it and saved a state with the gamepad. The whole session of the criterion was only played with
  simulated keys until now.

## Decisions

The user said to go on up to M9 with no approval of each decision, so these are the recommended answers.

1. **Escape, or L and R together, open the menu, and close it.** Games never see L and R, because the console does not
   have them, and with both it does not open by mistake. The new action is `menu` in the config file.
2. **No key quits at once any more.** Escape opens the menu, where QUIT is. The action `quit` still exists, for who
   gives it a key.
3. **The buttons that are held when a menu closes do not reach the game** until they are let go: the A that chose RESUME
   would make the character jump. The same goes for the A that chose the game in the list. The directions do reach it,
   because held through the logo they choose the colours of a game of the original.
4. **To start again is to turn the console off and on**: the save is written, and a new console reads it, with its boot
   ROM if it has one. The console has no button for it either. If the save cannot be written, the game goes on instead,
   and says why. The same goes for BACK TO LIST.
5. **QUIT ends the program**, from a game too, and BACK TO LIST is there only when there is a list.
6. **The picture of a state is the state itself**, loaded in another console that never runs. Nothing more is kept in
   the file, so the states of before have pictures too.
7. **The keys of the window do nothing while the menu is open**, except the ones for the sound and to quit.
8. **L and R alone act when they are let go**, and not at all if both were held. Otherwise, with a state on each, to
   open the menu would save over a slot, or lose the game.
9. **A menu that closes ends the pause of the key P too**: who chose RESUME wants to play.

## References

- ruby-nes' plan 38

## Manual test

1. Run `bundle exec exe/ruby-gbc`, choose a game, and press L and R together. Expected: the menu over the paused
   picture.
2. Choose SAVE STATE and a slot with A. Expected: the game goes on, and says that the slot was saved.
3. Play a little, open the menu, and choose LOAD STATE. Expected: the picture of that moment beside the slot, and the
   game goes back to it.
4. Open the menu and choose BACK TO LIST, open it there, and choose QUIT. Expected: the program ends.

## Jargon

None new.
