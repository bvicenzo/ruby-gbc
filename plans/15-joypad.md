# 15 — Joypad

**Status:** pending
**Depends on:** [10](10-ppu-registers-and-timing.md)
**Loop:** plan loop, correctness loop

## Goal

The button matrix behind JOYP, its interrupt, and an input interface that every frontend and script uses.

## In plain words

The eight buttons are wired as two groups of four. The game first says which group it wants, then reads four bits. A
pressed button reads as 0, not 1.

## Context

- The register, its two selection bits and the inverted sense:
  [Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html).
- The interrupt is requested when one of the four lower bits goes from high to low:
  [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html).

## Scope

In: `Joypad`, its interrupt, `Joypad::Buttons`, scripted input for specs and benchmarks.
Out: keyboards and gamepads (plans 18 and 35), the Super Game Boy's use of the register (backlog).

## Design notes

- A frontend hands over the set of held buttons as one Integer, once per frame, before the frame runs. The core never
  asks a frontend for anything.
- Opposite directions held together are possible on a keyboard and not on a real pad. The frontend filters them, not the
  core.
- A button wakes the console from `STOP`, which nothing does since plan 05. With a selected button already held, `STOP`
  halts the CPU or does nothing ([chart](https://gbdev.io/pandocs/Reducing_Power_Consumption.html)).
- `STOP` resets DIV, which only ticks again when the console wakes
  ([Timer](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html)). Since plan 05 it does neither, and only now can
  a program see it (plan 07, decision 3).
- An input script is a YAML list of frame numbers and buttons, so a run can be repeated exactly.

## Tasks

- [ ] `Joypad`: selection, reading, both groups selected at once
- [ ] The interrupt
- [ ] `Joypad::Script`

## Acceptance criteria

- [ ] Each button is read in its group and only there.
- [ ] A press requests the interrupt only when its group is selected; selecting the group of a button already held
  requests it too.
- [ ] The same script gives the same frames twice.

## Open decisions

1. Whether contact bounce is modelled. Recommendation: no; it is random on the hardware.

## References

[Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html),
[Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html),
[TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) chapter 7

## Manual test

1. Run `bundle exec rspec spec/ruby/gbc/joypad_spec.rb`. Expected: one line per button and per group, all green.

## Jargon

- **Matrix**: wires in rows and columns, so that few pins read many buttons.
