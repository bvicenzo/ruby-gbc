# 35 — Gamepad

**Status:** pending
**Depends on:** [18](18-raylib-window-and-cli.md)
**Loop:** plan loop

## Goal

Play with a USB or Bluetooth gamepad, and choose the buttons in a config file.

## In plain words

Plug in a controller and play.

## Context

ruby-nes' plan 36 settled the reading of gamepads through raylib and their mappings.

## Scope

In: gamepads, `config.yml` with keys and buttons, hot-plugging.
Out: changing them on screen (plan 37).

## Design notes

The keyboard and the first gamepad are combined. The config is read from the XDG config directory, and a mistake in it
names its line.

## Tasks

- [ ] Reading and combining
- [ ] The config file

## Acceptance criteria

- [ ] The user's controller plays a game from start to end.
- [ ] Unplugging it in a game does not hold a button down.

## Open decisions

None yet.

## References

ruby-nes' plan 36

## Manual test

1. Connect the controller, start a game and play. Expected: every button answers.

## Jargon

- **Hot-plugging**: connecting a device while the program runs.
