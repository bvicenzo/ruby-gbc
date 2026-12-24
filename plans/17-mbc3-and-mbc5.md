# 17 — MBC3 and MBC5

**Status:** in progress (base 54b0297)
**Depends on:** [08](08-mbc1.md), [16](16-headless-frontend.md)
**Loop:** plan loop, correctness loop

## Goal

The two mappers that cover most of the remaining library, without MBC3's clock, and confirmation of which mapper each
reference game uses.

## In plain words

Two newer versions of the page-swapping chip. With them and MBC1, most cartridges run, all our reference games
among them.

## Context

- [MBC3](https://gbdev.io/pandocs/MBC3.html): 7-bit ROM bank, where 0 becomes 1; RAM banks; the clock's registers share
  the RAM's window.
- [MBC5](https://gbdev.io/pandocs/MBC5.html): 9-bit ROM bank, where 0 stays 0; up to 16 RAM banks; on rumble cartridges
  bit 3 drives the motor.
- The reference games' headers, read on 2026-12-23: Pokémon Red (`$13`) and Pokémon Crystal (`$10`) use MBC3; The King
  of Fighters '95 and '96 (`$01`) use MBC1, from plan 08. None uses MBC5, which is here for the rest of the library.

## Scope

In: `Mappers::Mbc3` without its clock, `Mappers::Mbc5`.
Out: the clock (plan 30), rumble (ignored, a known gap), MBC2 and the rarer mappers (backlog).

## Design notes

- Both reuse `Mappers::BankWindows`; only the register decoding differs.
- MBC3's clock registers are selectable and read as a stopped clock until plan 30 (decision 3).

## Tasks

- [x] `Mappers::Mbc3`
- [x] `Mappers::Mbc5`
- [x] Boot each reference game headless and record the result in `docs/reference-games.md`

## Acceptance criteria

- [x] The 8 ROMs of Mooneye's `emulator-only/mbc5` pass.
- [x] Mooneye's `acceptance/oam_dma/sources-GS` passes. It was left by plan 13 because its cartridge has an MBC5.
- [x] `mbc3-tester` matches its DMG picture after 41 frames (decision 4).
- [x] Each DMG reference game present in `roms/` reaches its title screen headless.

## Decisions

1. **The MBC30 is supported**, although the first recommendation was "not now". It is an MBC3 that reaches twice as much
   memory. The ROM of `mbc3-tester` has 4 MiB, which only an MBC30 reaches, and its picture has every bank ticked. The
   header does not tell the two chips apart, so the size of the ROM does: above 2 MiB, the bank's number has 8 bits.
2. **Only `$0A` enables the RAM of an MBC5.** Pan Docs says that any value with `$A` in the low 4 bits does. gb-ctr
   (18.1) says that the register has 8 bits and wants exactly `$0A`, and SameBoy does the same. No test ROM of ours
   decides it, so the two that agree do.
3. **The stopped clock gives no warning.** The core prints nothing; it is a known gap in `docs/architecture.md`.
4. **`mbc3-tester` is judged after 41 frames, and not 40.** Its notes say "after first 40 frames". The ROM ticks its last
   bank after the fortieth, so the tick is on the screen in the next one. SameBoy goes through the same pictures, with
   the same number of pixels left to change in each. The picture that we expect was not touched.
5. **Which numbers choose the RAM of an MBC3 follows SameBoy**, since Pan Docs does not say. The number has 4 bits. In a
   cartridge with a clock, only those that the chip reaches do, 4 banks or the 8 of an MBC30, and a smaller RAM starts
   again from its first bank. The others, which are no register of the clock either, give `$FF`. SameBoy gives that for
   the numbers 4 to 7, and for `$D` to `$F` what the wires had before, which soon becomes `$FF`. In a cartridge with no
   clock, all of them choose a bank of the RAM.

## What was done

- `Mappers::Mbc3` and `Mappers::Mbc5`, on the windows of plan 08. The size of the ROM tells an MBC30.
- The 8 ROMs of Mooneye about the MBC5, `sources-GS` and `mbc3-tester` pass. The 145 ROMs of Gambatte that were waiting
  for the MBC5 run too: 139 pass, and the other 6 fail for reasons already known (`docs/test-roms.md`).
- The four reference games were played with no window, and what each shows is in `docs/reference-games.md`. Pokémon
  Crystal says that it needs a Game Boy Color, as it does on a real DMG.

## References

[MBC3](https://gbdev.io/pandocs/MBC3.html), [MBC5](https://gbdev.io/pandocs/MBC5.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 16 and 18,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[MBC3 Bank Tester](https://github.com/EricKirschenmann/MBC3-Tester-gb)

## Manual test

1. Run `bundle exec exe/ruby-gbc run roms/pokemon-red.gb --frames 400 --screenshot tmp/red.png`. Expected: a picture of
   the introduction, with the words GAME FREAK.
2. The same with `roms/pokemon-crystal.gbc` and 600 frames. Expected: a notice that the game is only for the Color.

## Jargon

- **MBC30**: a larger version of the MBC3, with twice as many banks.
- **Rumble**: a motor in the cartridge that shakes the console.
