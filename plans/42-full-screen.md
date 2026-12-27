# 42 — Full screen

**Status:** done (2026-12-26)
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

## Design notes

- `Frontends::MonitorAwake` is told in each frame whether somebody plays, and asks the desktop. Each desktop has its
  way: `MonitorAwake::Hyprland` and `MonitorAwake::ScreenSaver`, for GNOME, KDE and most of the others.
- `Window::Display` has the size of the window, the full screen, and where the picture goes.
- The settings `full_screen` and `fit` join those of plan 41, in the file and on the screen.

## Tasks

- [x] The full screen, and how the picture fits
- [x] The monitor stays awake on GNOME, KDE and Hyprland
- [x] Where no known way exists, nothing happens and nothing fails, with a spec

## Acceptance criteria

- [ ] Ten minutes with only the gamepad, and the monitor stays on. With this, **milestone M9**.

## What was done

- `Window::Display`: the size of the window, the full screen, and where the picture goes. `Window::Fit` has the three
  ways to fit it.
- `Frontends::MonitorAwake`: asks the desktop to keep the monitor on while a game runs.
- The full screen worked in the hands of the user. The screensaver started once while they tried it, and why is not
  known. After that the program began to ask the service of the desktop first, and Omarchy's listed it as "Playing a
  game". The ten minutes of the criterion are still to be tried, and milestone M9 waits for them.

## Decisions

The user said to go on up to M9 with no approval of each decision, so these are the recommended answers.

1. **The window fills the monitor with no border, and the mode of the monitor does not change.** It is quick, and works
   the same on every desktop.
2. **The picture is as large as it can be with its shape, unless who plays chooses otherwise.** Then the pixels may
   differ in size by one of the monitor. `whole` gives them all the same size, with a larger border, and `stretch` fills
   everything. In ruby-nes the user expected the picture to fill the monitor.
3. **The size of the window and the place of the picture are looked at in each frame.** So the picture is right also
   where the desktop ignores the size that we ask for.
4. **F11 goes to the full screen and back**, and the gamepad has nothing for it by default. What the window is at the
   end is kept for the next time.
5. **The monitor stays on only while a game runs.** Paused, in a menu, in the list, or with another window in focus, it
   may turn off.
6. **When a desktop has a way but it fails, the program says so once in the terminal, and does not ask again.** When
   there is no way, it says nothing. When the desktop fails to take the request back, the program leaves the bus, which
   does the same, and asks again in the next game.
7. **The service that desktops share is asked first, and Hyprland itself only when there is none.** In ruby-nes it is
   the other way round, because then nobody had that service on Omarchy. The shell of Omarchy 4.6.3 has it.
8. **That service is asked through the gem ruby-dbus**, which is in Ruby and is only for the window. Without the gem
   it is as if there were no way.

## Known gaps

- GNOME and KDE were tried only with a service made for the specs. A real one was not at hand.
- A service that starts only when somebody asks for it is not found, and then the monitor may turn off.
- If the service starts again in the middle of a game, the monitor may turn off until the next pause.
- A Hyprland so old that it knows neither command, in a session with no such service, only gives a message.

## References

- [Idle Inhibition Service](https://specifications.freedesktop.org/idle-inhibit-spec/latest/), of freedesktop.org
- [Hyprland 0.56.2](https://github.com/hyprwm/Hyprland/tree/v0.56.2/src): `protocols/IdleNotify.cpp` and
  `debug/HyprCtl.cpp`
- ruby-nes' plans 42 and 43

## Manual test

1. Play in full screen with the gamepad for longer than the monitor takes to turn off. Expected: it stays on.

## Jargon

D-Bus, in the [glossary](../docs/GLOSSARY.md).
