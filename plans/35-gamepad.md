# 35 — Gamepad

**Status:** done (2026-12-26)
**Depends on:** [18](18-raylib-window-and-cli.md)
**Loop:** plan loop

## Goal

Play with a USB or Bluetooth gamepad, and choose the keys and the buttons in a config file.

## In plain words

Plug in a controller and play. Who does not like where a button is writes another place in a text file.

## Context

ruby-nes' plan 36 settled the reading of gamepads through raylib. raylib knows the layout of many gamepads, from a list
that other programs share too, and names each button by its place: `right_face_down` is the lowest of the four on the
right. So the same defaults work on all of them. The gamepad of the user is in that list, and raylib in our window makes
it gamepad 0 (2026-12-26).

## Scope

In: gamepads, `config.yml` with keys and buttons, connecting and pulling out while a game runs.
Out: changing them on screen, and a menu that the gamepad opens (plan 37); a second player.

## Design notes

- `Frontends::Controls` knows what the one who plays wants, whatever it comes from: which of the eight buttons are held,
  and which actions of the window were asked for. It asks devices, which only answer `held?(name)` and `pressed?(name)`.
- `Window::Keyboard` and `Window::Gamepad` are the two devices. The stick of a gamepad is four more names,
  `left_stick_up` and the others, so nothing else has to know that sticks exist.
- `Frontends::Config` is what the file says, and `Config::Entry` a value in it, which knows its line.

## Tasks

- [x] The controls, with devices
- [x] The config file
- [x] The gamepad in the window

## Acceptance criteria

- [x] The user's controller plays a game from start to end.
- [ ] Unplugging it in a game does not hold a button down.
- [x] A mistake in the config file is told with its line.

## What was done

- `Frontends::Controls`, which joins the keyboard and the gamepads, and `Frontends::Config`, which reads the file with
  the keys and the buttons and tells the line of a mistake.
- `Window::Gamepad`: the buttons, the stick, L and R, and the gamepads that raylib does not know.
- The user played with their gamepad, and all was right. Pulling the cable out in a game has only specs until now.

## Decisions

The user said to go on up to M9 with no approval of each decision, so these are the recommended answers.

1. **The defaults go by the letter**, as in ruby-nes: A is the button on the right and B the lowest one, as on
   Nintendo's own gamepads, and the other two repeat them (the highest is A, and the one on the left is B). Select and
   Start are the two in the middle.
2. **The keyboard and all gamepads are added together**, and opposite directions cancel each other after that. The plan
   said the first gamepad only. But the receiver of a mouse may look like a gamepad to the system and take that place,
   and the real one would do nothing.
3. **The left stick is the directions too**, from half of the way on, so that one that does not rest in the middle holds
   nothing.
4. **The actions of the window have no button by default.** Those that are left, L and R, are easy to press by mistake,
   and an old state would then take the place of the game. The file can give them.
5. **The file is `~/.config/ruby-gbc/config.yml`**, or where `XDG_CONFIG_HOME` says, and `--config` names another. Only
   what it names changes. What it gives to one action is taken from the one that had it by default.
6. **A mistake stops the program before the window opens**, with the line. To play with other keys than those that were
   asked for would be harder to understand.
7. **`gamepad_mappings` teaches raylib a gamepad that it does not know**, in the format of the list that programs share
   ([SDL_GameControllerDB](https://github.com/mdqinc/SDL_GameControllerDB)). raylib's answer is the same whether it can
   read a line or not, so we check the form of each line, and not what it says.
8. **The line of a mistake in YAML is ours, and not that of Ruby's library**, which gives the line where the broken part
   starts, often the first of the file. We take the longest beginning of the file that is right, and say the next line.

## From ruby-nes

The defaults, the rules of the file, the dead zone of the stick, and asking in every frame whether the gamepad is there.
What is not the same: one player with all the gamepads, one class for the controls of all devices, the stick as names
like the others, and the line of each mistake.

## References

- ruby-nes' plan 36
- [raylib's functions](https://www.raylib.com/cheatsheet/cheatsheet.html)
- [XDG Base Directory](https://specifications.freedesktop.org/basedir/latest/)

## Manual test

1. Connect the controller, start a game and play. Expected: every button answers.
2. Hold a direction and pull out the cable. Expected: the character stops. Connect it again: it answers, with no
   restart.
3. Write `keys:` and, in the next line, two spaces and `a: spacebar`, in `~/.config/ruby-gbc/config.yml`, and start a
   game. Expected: it says that line 2 names no key. With `a: space`, the space bar is A.

## Jargon

- **Hot-plugging**: connecting a device while the program runs.
- **Dead zone**: how far a stick can be from the middle and still count as resting.
