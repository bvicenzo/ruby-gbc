# 36 — ROM browser

**Status:** pending
**Depends on:** [20](20-battery-saves.md), [35](35-gamepad.md)
**Loop:** plan loop

## Goal

`ruby-gbc` with no ROM opens a list of the games in a folder, driven by keyboard or gamepad.

## In plain words

A menu to choose the game, like a console's.

## Context

ruby-nes' plan 37 settled the screens, the previews and one window for the whole session.

## Scope

In: the list, starting a game and coming back.
Out: menus inside a game (plan 37).

## Design notes

Titles come from the header, and the list shows which model a game is for. The screens are drawn at 160 × 144 in the
frame buffer's own format, so they use the same path as a game.

## Tasks

- [ ] The list and its font
- [ ] Previews
- [ ] One window for the session

## Acceptance criteria

- [ ] Choosing, playing and returning work without a terminal.

## Open decisions

1. Whether to include previews. Recommendation: decide after the list exists.

## References

ruby-nes' plan 37

## Manual test

1. Run `bundle exec exe/ruby-gbc`. Expected: the list of the games in your folder.

## Jargon

None new.
