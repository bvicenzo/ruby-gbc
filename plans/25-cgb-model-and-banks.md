# 25 — CGB model and banks

**Status:** done (2026-12-25)
**Depends on:** [24](24-dmg-performance-pass.md)
**Loop:** plan loop, correctness loop

## Goal

The `Cgb` model beside `Dmg`: its post-boot state, its memory banks and its registers, with the picture still in greys.

## In plain words

The Color is the same console with more memory and new controls. First we add the memory and the controls; the colours
come next.

## Context

- [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html): VBK, WBK, SPD, SYS, OPRI, `$FF72-$FF75`. The post-boot
  state: [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html). The revision is CPU CGB E.
- Registers that do not exist in Non-CGB mode read as documented there.

## Scope

In: both consoles as models, 2 VRAM and 8 WRAM banks, the registers, the fast clock of the serial port, the separate
wires of work RAM, `--model cgb`, and the registers and the state after boot of Non-CGB mode. Out: colours and the
timing of the picture (plan 26), the colours of DMG games (plan 27), speed and the details of the OAM DMA on the Color
(plan 28), the sound (plan 31), infrared (reads as no signal).

## Design notes

- `Dmg` must not slow down: this plan measures it before and after.
- Banks only change entries of the window tables of plan 02.
- The CGB's timer may differ from the DMG's when TAC is written, and the sources disagree about how (plan 07, decision
  2). Gambatte's `tima` ROMs marked `cgb04c` can judge it, and they did (decision 5).
- Mooneye's ROMs for the Color say nothing about it in their headers, so the console runs them in Non-CGB mode.

## Tasks

- [x] The model as a composition, chosen by the header or by option
- [x] VRAM and WRAM banks
- [x] `$FEA0-$FEFF` as revision E answers it ([Memory Map](https://gbdev.io/pandocs/Memory_Map.html))
- [x] Registers and post-boot state
- [x] The CGB's rule for writes to TAC: it has none of its own (decision 5)
- [x] The fast clock of the serial port, and the separate wires of work RAM
- [x] Gambatte's answers for the Color in the report of the test ROMs

## Acceptance criteria

- [x] Mooneye's `misc/boot_regs-cgb`, `misc/boot_hwio-C`, `misc/boot_div-cgbABCDE` and `misc/bits/unused_hwio-C` pass,
  or each has a recorded reason that names the plan that closes it.
- [x] The DMG digests are unchanged and its speed is within the noise.
- [x] Gambatte's `display_startstate`, `div` and `tima` pass for the Color, or each that does not has a recorded reason.

## Decisions

1. **A model is a module that answers the same names as the others**: what the console is made of, and what its boot ROM
   leaves. `Dmg` is one, `Cgb` another, and `Cgb::NonCgbMode` the third. `Console.new(cartridge:, model:)` takes one,
   the DMG if nobody says, and reads tables and numbers from it. So nothing asks which model it is after the console is
   built. The other way, a class of each part for each model, would repeat what is equal.
2. **Non-CGB mode comes in now, with its registers and its state after boot**, because Mooneye's ROMs for the Color run
   in it. Its colours stay for plan 27: until then a DMG game on the Color is grey.
3. **The header chooses the model, and `--model` insists.** This is what decision 1 of the architecture says. A game
   that supports the Color runs on `Cgb`; with `--model dmg` it runs as on the original. The test ROMs say their model
   themselves, because many of those for the DMG have the flag of the Color.
4. **One class for the simple registers.** `Cgb::Register` keeps the bits that a program may write, and gives the
   others as 1. The two banks are registers that also tell somebody when they change.
5. **The timer has no rule of its own on the Color.** Pan Docs and TCAGBD say that turning it off never counts there.
   With that rule 14 more ROMs of Gambatte for the CPU CGB C fail; with that of the DMG they pass, and SameBoy uses it
   too.
6. **JOYP is `$FF` after boot**, as Mooneye's `boot_hwio-C` expects. Pan Docs has `$C7 or $CF`.
7. **The system counter starts at `$1E9C`, and at `$2674` in Non-CGB mode.** TCAGBD 5.1 gives `$1EA0` and `$267C`. As on
   the DMG, we count from after the fetch of the first instruction; Gambatte's `div` ROMs agree with the first. In the
   second, Mooneye's `boot_div-cgbABCDE` wants one machine cycle less.
8. **The picture starts at the dot 164 of the line 144.** No document says it. It is the only dot of that line, and of
   the two around it, with which the ten ROMs of Gambatte's `display_startstate` for the Color pass. In Non-CGB mode
   nothing measures it: we add the time that the boot ROM takes more, by the system counter.
9. **Work RAM has wires of its own**, so the OAM DMA and the CPU can use it and the cartridge at the same time
   ([OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html#oam-dma-bus-conflicts)). What happens in a conflict differs
   in ways that no document describes, and that wait for plan 28, with the DMA at both speeds.
10. **Video RAM starts empty.** The boot ROM of the Color leaves tiles of its logo there. No program that we know counts
    on them, and plan 33 can use a real boot ROM. **Plan 33 overturned this:** the tiles are there now.
11. **RP reads `$3E` with nothing at the other end**, as Pan Docs says. SameBoy reads `$2E` in the revision E. No test
    ROM that we have judges it.
12. **SYS reads `$FF`**, as an address with no register does. Only the boot ROM can use it, and Pan Docs does not say
    what it reads later.

## What was done

- `Dmg`, `Cgb` and `Cgb::NonCgbMode` answer the same names, and `Console.new(cartridge:, model:)` takes one.
  `Models.choose` picks it by the header, or by `--model`.
- The banks, the registers of the Color, the area after OAM, the fast clock of the serial port, and the wires of work
  RAM for the OAM DMA.
- `RomRun`, `GambatteRun`, `RomFamily` and the report run a ROM on either console.
- `boot_regs-cgb`, `boot_div-cgbABCDE` and `unused_hwio-C` pass. `boot_hwio-C` lacks only the indexes of the palettes,
  and passes with them in a trial: plan 26.
- All of `display_startstate` and `div` pass, and all of `tima` but `tc00_irq_late_retrigger_2`: plan 28.
- The first run of the other ROMs on the Color shows what plans 26, 28 and 31 have to do. Their notes say it, and
  [the table](../docs/test-roms.md#how-many-pass) counts it.
- The DMG has the same digests, and from -1.2% to +0.4% of the speed ([5 rounds](../docs/benchmarks.md)).

## References

[CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html),
[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

## Manual test

1. Run `RUBYOPT=--yjit bundle exec rake test_roms:report`. Expected: the rows about the Color, with these ROMs passing.
2. Run `bundle exec exe/ruby-gbc run roms/<Pokémon Crystal> --frames 600 --screenshot tmp/crystal.png`. Expected: a grey
   picture of the game. With `--model dmg`, the screen that says that it is only for the Color.

## Jargon

- **CGB Mode**: the Color with its extras on.
- **Non-CGB mode**: the Color behaving like the original, for its games.
- **Bank**: one of several pieces of memory that a program sees at the same addresses, one at a time.
