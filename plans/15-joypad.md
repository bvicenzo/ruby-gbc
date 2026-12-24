# 15 — Joypad

**Status:** in progress (base bf5d010)
**Depends on:** [10](10-ppu-registers-and-timing.md)
**Loop:** plan loop, correctness loop

## Goal

The button matrix behind JOYP, its interrupt, the way out of `STOP`, and an input interface that every frontend and
script uses.

## In plain words

The eight buttons are wired as two groups of four. The game first says which group it wants, then reads four bits. A
pressed button reads as 0, not 1.

## Context

- The register, its two selection bits and the inverted sense:
  [Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html).
- The interrupt is requested when the number of buttons that are held, among those selected, stops being zero:
  [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html#int-60--joypad-interrupt).

## Scope

In: `Joypad`, its interrupt, `STOP` with the buttons, scripted input for specs and benchmarks.
Out: keyboards and gamepads (plans 18 and 35), the Super Game Boy's use of the register (backlog).

## How the four wires work

The console has four wires for eight buttons. Each group connects its buttons to the wires only while its selection bit
is 0. A wire is low, and reads 0, while any connected button is held.

| Bit of JOYP | Directions (bit 4 is 0) | Buttons (bit 5 is 0) |
|---|---|---|
| 0 | Right | A |
| 1 | Left | B |
| 2 | Up | Select |
| 3 | Down | Start |

With both groups selected, a wire is low if either of its two buttons is held. With none, all read 1. The two highest
bits always read 1.

**The interrupt** is requested when a wire goes low and all of them were high. A press does it, if its group is
selected and nothing else in it is held. So does the program, when it selects the group of a button already held.

## STOP

What it does on the DMG depends on two questions
([chart](https://gbdev.io/pandocs/Reducing_Power_Consumption.html#using-the-stop-instruction)):

| | No interrupt pending | An interrupt pending |
|---|---|---|
| **A selected button is held** | 2 bytes, and the CPU halts | 1 byte, and nothing else |
| **None is** | 2 bytes, and the console stops | 1 byte, and the console stops |

When the console stops, DIV goes back to 0, and stays there until a wire goes low. Then the CPU goes on.

## Design notes

- A frontend hands over the set of held buttons as one Integer, once per frame, before the frame runs. The core never
  asks a frontend for anything.
- Opposite directions held together are possible on a keyboard and not on a real pad. The frontend filters them, not the
  core.
- An input script is a YAML list of frame numbers and buttons, so a run can be repeated exactly.
- The timer and the serial port count with the counter behind DIV, so they stand still with it. The PPU and the OAM DMA
  go on while the console is stopped, though the hardware stops them too. No licensed game stops a DMG (Pan Docs), so it
  stays a known gap.

## Tasks

- [x] `Joypad`: selection, reading, both groups selected at once
- [x] The interrupt
- [x] `STOP` with the buttons, and DIV
- [x] `Joypad::Script`

## Acceptance criteria

- [x] Each button is read in its group and only there.
- [x] A press requests the interrupt only when its group is selected and nothing else in it is held; selecting the group
      of a button already held requests it too.
- [x] GBMicrotest's `poweron_joy_000` passes, and the ROMs of Gambatte about the OAM DMA that read JOYP.
- [x] A stopped console wakes up with a selected button, and not with another.
- [x] The same script gives the same frames twice.

## Decisions

1. **Contact bounce is not modelled**: it is random on the hardware.
2. **After the boot ROM, JOYP is `$CF`**: both groups selected and no button held
   ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers)).
3. **A script says which buttons are held from a frame on**, and not each press and release. The last line counts until
   the end, so what is held in any frame is easy to read.

4. **Another button, pressed while one is held, requests no interrupt.** The sources disagree. Pan Docs
   ([Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html#int-60--joypad-interrupt)) and TCAGBD (7.3 and
   7.4) say that the four wires are joined in one signal, which is low already. SameBoy requests it for any wire that
   goes low. No test ROM that we found judges it, so we follow the two documents.

## What was done

- The joypad with its interrupt, and `Console#buttons=`, which takes all the buttons that are held as one number.
- `STOP` follows the whole chart, and a button takes the console out of it.
- `Joypad::Script` reads the buttons of a run from a YAML file, and says in a sentence what is wrong with it.
- `poweron_joy_000` of GBMicrotest passes, and 26 more ROMs of Gambatte.

## References

[Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html),
[Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html),
[Reducing Power Consumption](https://gbdev.io/pandocs/Reducing_Power_Consumption.html),
[SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/joypad.c),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapter 7

## Manual test

1. Run `bundle exec rspec spec/ruby/gbc/joypad_spec.rb`. Expected: one line per button and per group, all green.

## Jargon

- **Matrix**: wires in rows and columns, so that few pins read many buttons.
- **Contact bounce**: the metal of a button that touches and lets go some times when it is pressed.
