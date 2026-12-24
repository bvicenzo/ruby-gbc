# 17 — MBC3 and MBC5

**Status:** pending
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
- MBC3's clock registers are selectable and read as a stopped clock until plan 30, with a warning once.

## Tasks

- [ ] `Mappers::Mbc3`
- [ ] `Mappers::Mbc5`
- [ ] Boot each reference game headless and record the result in `docs/reference-games.md`

## Acceptance criteria

- [ ] The 8 ROMs of Mooneye's `emulator-only/mbc5` pass.
- [ ] Mooneye's `acceptance/oam_dma/sources-GS` passes. It was left by plan 13 because its cartridge has an MBC5.
- [ ] `mbc3-tester` matches its DMG picture after 40 frames.
- [ ] Each DMG reference game present in `roms/` reaches its title screen headless.

## Open decisions

1. MBC30 support, which Pan Docs says only the Japanese Pokémon Crystal uses. Recommendation: not now.

## References

[MBC3](https://gbdev.io/pandocs/MBC3.html), [MBC5](https://gbdev.io/pandocs/MBC5.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 16 and 18,
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[MBC3 Bank Tester](https://github.com/EricKirschenmann/MBC3-Tester-gb)

## Manual test

1. Run `bundle exec exe/ruby-gbc run roms/<Pokémon Red> --frames 1500 --screenshot tmp/red.png`. Expected: a picture of
   the introduction or the title.

## Jargon

- **Rumble**: a motor in the cartridge that shakes the console.
