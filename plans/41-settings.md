# 41 — Settings

**Status:** pending
**Depends on:** [37](37-pause-menu.md)
**Loop:** plan loop

## Goal

The controls, the volume, the colours and the console of the next game, changed on the screen and kept in the config
file.

## In plain words

Everything that until now needed a text file or an option, in menus.

## Context

ruby-nes' plans 40 and 41 settled these screens, and how the program writes in a file that the user also edits.

## Scope

In: the controls, the volume, the size of the window, the correction of the colours, the palette and the model.
Out: the full screen (plan 42).

## Tasks

- [ ] The program writes the config file, and keeps what the user wrote in it
- [ ] The screen of the controls
- [ ] The screen of the settings

## Acceptance criteria

- [ ] Each setting can be changed with only the gamepad, and is still there in the next session.

## Open decisions

1. What wins when an option of the command line and the file disagree.

## References

- ruby-nes' plans 40 and 41

## Manual test

1. Change the volume in the menu, quit, and start again. Expected: the same volume.

## Jargon

None new.
