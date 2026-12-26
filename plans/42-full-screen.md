# 42 — Full screen

**Status:** pending
**Depends on:** [41](41-settings.md)
**Loop:** plan loop

## Goal

The game in the whole monitor, which stays awake while somebody plays.

## In plain words

A monitor turns itself off when nobody uses the keyboard or the mouse, and it does not count a gamepad.

## Context

ruby-nes' plans 42 and 43 settled both on GNOME, KDE and Hyprland.

## Scope

In: the full screen, the ways to fit the picture in it, and keeping the monitor awake.
Out: other systems than Linux. There the program does nothing about the monitor, and goes on.

## Tasks

- [ ] The full screen, and how the picture fits
- [ ] The monitor stays awake on GNOME, KDE and Hyprland
- [ ] Where no known way exists, nothing happens and nothing fails, with a spec

## Acceptance criteria

- [ ] Ten minutes with only the gamepad, and the monitor stays on. With this, **milestone M9**.

## References

- ruby-nes' plans 42 and 43

## Manual test

1. Play in full screen with the gamepad for longer than the monitor takes to turn off. Expected: it stays on.

## Jargon

None new.
