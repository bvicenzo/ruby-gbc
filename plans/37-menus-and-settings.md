# 37 — Menus and settings

**Status:** pending
**Depends on:** [34](34-save-states.md), [36](36-rom-browser.md)
**Loop:** plan loop

## Goal

A pause menu and on-screen settings: states, controls, volume, scale, palette and model.

## In plain words

Everything that until now needed a config file or an option, in menus.

## Context

ruby-nes' plans 38 and 40 to 43 settled these screens, fullscreen and keeping the monitor awake on the common Linux
desktops.

## Scope

In: the pause menu, controls, volume, video, fullscreen, the DMG's palette.
Out: new features of the core.

## Design notes

To be split in two or three plans when it starts, so that each can be reviewed at once.

## Tasks

- [ ] Split the plan
- [ ] The pause menu
- [ ] Controls, volume and video
- [ ] Fullscreen and the screen saver on GNOME, KDE and Hyprland

## Acceptance criteria

- [ ] A session from start to end with only the gamepad. **Milestone M9.**

## Open decisions

1. How to split it.

## References

ruby-nes' plans 38 and 40 to 43

## Manual test

1. Press Escape in a game. Expected: the menu over the paused picture.

## Jargon

None new.
