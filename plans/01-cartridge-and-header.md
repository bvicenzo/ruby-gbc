# 01 — Cartridge and header

**Status:** pending
**Depends on:** [00](00-test-rom-harness.md)
**Loop:** plan loop, correctness loop

## Goal

Load a ROM file and read what its header declares: title, mapper, ROM and RAM sizes, battery, clock and CGB flag.

## In plain words

Every cartridge carries an identity card at a fixed place. It says which chip it has, how much memory, and whether it is
a Color game. We read it instead of guessing from the file name.

## Context

[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html) gives every field:

| Address | Field |
|---|---|
| `$0104-$0133` | logo |
| `$0134-$0143` | title; the last byte is the CGB flag in newer cartridges |
| `$0143` | bit 7 set: supports the Color. `$80` works on both, `$C0` is Color-only |
| `$0147` | cartridge type: mapper, RAM, battery, timer, rumble |
| `$0148` | ROM size: 32 KiB shifted left by the value |
| `$0149` | RAM size: 0, 8, 32, 128 or 64 KiB for `$00`, `$02`, `$03`, `$04`, `$05` |
| `$014D` | header checksum |

The reference games' headers, read with a throwaway script on 2026-12-23, to compare with what this plan's code reads:

| Game | File in `roms/` | `$0143` | `$0147` | ROM | RAM |
|---|---|---|---|---|---|
| Pokémon Red | `pokemon-red.gb` | `$00`, DMG | `$13`, MBC3 + RAM + battery | 1 MiB | 32 KiB |
| The King of Fighters '95 (USA) | `king-of-fighters-95.gb` | `$00`, DMG | `$01`, MBC1 | 512 KiB | none |
| Nettou The King of Fighters '96 (Japan) | `king-of-fighters-96.gb` | `$00`, DMG | `$01`, MBC1 | 512 KiB | none |
| Pokémon Crystal (USA, Europe, version 1.1) | `pokemon-crystal.gbc` | `$C0`, Color-only | `$10`, MBC3 + clock + RAM + battery | 2 MiB | 32 KiB |

## Scope

In: `Cartridge`, `Cartridge::Header`, `Cartridge::Loader`, their errors, and a rake task that prints a header.
Out: mappers (plans 02, 08, 17), saves (plan 20).

## Design notes

- `Header` is a frozen `Data`: it is read once, off the hot path.
- The cartridge type becomes a mapper name and a set of features through a table with one row per documented code.
- Refused with a clear message: a file shorter than the header, a file shorter than the declared ROM, an unknown
  cartridge type.
- A wrong header checksum is a warning, not a refusal: the real console would lock up
  ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)), but we skip its boot ROM.
- The reference dumps have simple names, but dumps often come with commas, quotes and brackets, and rake splits its
  arguments at commas. The header task must work with those too, for example by taking the path from an environment
  variable.
- The ROM is an `Array` of Integer ([inherited findings](../docs/inherited-findings.md)).

## Tasks

- [ ] `Cartridge::Header`: each field, one example per row of the tables
- [ ] `Cartridge::Loader` and its errors
- [ ] `rake 'rom:header[path]'`
- [ ] Record the reference games' headers in `docs/reference-games.md`: mapper, sizes, flags and SHA-256, never the ROM

## Acceptance criteria

- [ ] Every ROM of the test collection loads.
- [ ] The headers of the dumps present in `roms/` are recorded, and the later plans that assume a mapper agree with
  them.
- [ ] A truncated or empty file gives a message, not a backtrace.

## Open decisions

1. Whether to load `.zip` files. Recommendation: no, for now.

## References

[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html), [MBCs](https://gbdev.io/pandocs/MBCs.html)

## Manual test

1. Put your dumps in `roms/` and run `bundle exec rake 'rom:header[roms/<file>]'` for each. Expected: title, mapper,
   sizes and flags.
2. Run it on a text file. Expected: one sentence saying it is not a Game Boy ROM.

## Jargon

- **Header**: the cartridge's identity card.
- **Dump**: a copy of a cartridge's contents in a file.
