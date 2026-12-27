# 41 — Settings

**Status:** done (2026-12-26)
**Depends on:** [37](37-pause-menu.md)
**Loop:** plan loop

## Goal

The controls, the volume, the colours and the console of the next game, changed on the screen and kept in the config
file.

## In plain words

Everything that until now needed a text file or an option, in menus.

## Context

ruby-nes' plans 40 and 41 settled these screens, and how the program writes in a file that the user also edits. What is
not the same here: there are two consoles, with palettes to choose for the games of the original, and the screen has 20
letters in a row, and not 32.

## Scope

In: the controls, the volume, the size of the window, the correction of the colours, the palette and the model.
Out: the full screen and how the picture fits in it (plan 42).

## Design notes

- `Frontends::Config` gets the settings: `volume`, `scale`, `colour_correction`, `model` and `palette`. It can also
  write itself as the text of the file, and what it writes reads back as the same.
- `Frontends::Volume` is the level and whether it is muted. The sound card applies it, and not the samples in Ruby.
- `Frontends::Settings` has the two screens: `Settings::Panel`, whose rows turn with left and right, and
  `Settings::Controls`, which waits for a key or a button.
- `CommandLine::ConfigFile` writes the file.
- `CommandLine::Preferences` knows what is on now, and tells the window when it changes.
- The menu learns to open any screen, so that it does not grow with each new one.

## Tasks

- [x] The settings in the config file, and the program writes it
- [x] The volume, with its keys
- [x] The screen of the settings
- [x] The screen of the controls

## Acceptance criteria

- [ ] Each setting can be changed with only the gamepad, and is still there in the next session.

## What was done

- `Frontends::Settings`: the screens that change the settings and the controls.
- `CommandLine::Preferences`: what is on, from the command line, the file and the screens. The program writes the file,
  and keeps the one written by hand.
- The volume, with its levels and its keys.
- The user changed the volume and the size. The independent review changed the five settings with a simulated gamepad.

## Decisions

The user said to go on up to M9 with no approval of each decision, so these are the recommended answers.

1. **An option of the command line wins over the file, for that run only.** The screen shows what is on, and writes only
   what who plays changed on it, so an option does not end up in the file because the screen was opened.
2. **The program writes the whole file again, and the comments in it are lost.** Ruby's YAML does not keep them, and a
   second file would leave two places to look. A file written by hand is kept beside it, as `config.yml.bak`, and no
   such copy is ever written over. The file is replaced at once, never half written. It is read again just before,
   because somebody may have changed it meanwhile.
3. **It writes when the menu closes, and at the end**, because the keys change the volume too, and only if something
   changed. If it cannot, the window says why, and the changes stay until the program ends.
4. **The volume has 11 levels, from 0% to 100%**, and each step sounds alike: the strength is the square of the level.
   Minus and equal change it, and M still takes the sound away. That the sound is off is not kept: a program that starts
   silent looks broken.
5. **The model and the palette are of the next game that is chosen**, and the screen says so. A game cannot change
   consoles half way. START AGAIN stays on the same console. A palette of the file, unlike one of the command line, is
   ignored by the games that cannot have one, because the file is for all games.
6. **A new key takes the place of the ones that the action had**, and leaves the action that had it. The screen says
   which one lost it. A button of the console is never left with nothing, because the menus need them: it gets the key
   that the other had, or keeps its own.
7. **The menu cannot lose its keys on the screen.** It is the way out, and without it a gamepad would be stuck. In the
   file it can be changed.
8. **To wait for a key ends by itself after five seconds**, or with what opens the menu.

## References

- ruby-nes' plans 40 and 41

## Manual test

1. Open the menu, choose SETTINGS, and change the volume with left and right. Expected: the sound changes at once in the
   game, when you go back to it.
2. Quit, and start again. Expected: the same volume.
3. Choose CONTROLS, then A, and press another button. Expected: that button is A from then on, and in the next session.

## Jargon

None new.
