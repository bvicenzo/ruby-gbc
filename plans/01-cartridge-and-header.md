# 01 — Cartridge and header

**Status:** done (2026-12-23)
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
| `$0148` | ROM size: 32 KiB shifted left by the value, from `$00` to `$08` |
| `$0149` | RAM size: 0, 2, 8, 32, 128 or 64 KiB for `$00` to `$05`; `$01` is disputed (decision 5) |
| `$014D` | header checksum |

The reference games' headers, read with a throwaway script on 2026-12-23, to compare with what this plan's code reads:

| Game | File in `roms/` | `$0143` | `$0147` | ROM | RAM |
|---|---|---|---|---|---|
| Pokémon Red | `pokemon-red.gb` | `$00`, DMG | `$13`, MBC3 + RAM + battery | 1 MiB | 32 KiB |
| The King of Fighters '95 (USA) | `king-of-fighters-95.gb` | `$00`, DMG | `$01`, MBC1 | 512 KiB | none |
| Nettou The King of Fighters '96 (Japan) | `king-of-fighters-96.gb` | `$00`, DMG | `$01`, MBC1 | 512 KiB | none |
| Pokémon Crystal (USA, Europe, version 1.1) | `pokemon-crystal.gbc` | `$C0`, Color-only | `$10`, MBC3 + clock + RAM + battery | 2 MiB | 32 KiB |

What the 4510 ROMs of the test collection hold, surveyed on 2026-12-23:

- All of them have the right logo and the right header checksum.
- Two are larger than they declare: `gbmicrotest/mbc1_rom_banks.gb` (2 MiB, declares 32 KiB) and
  `mooneye-test-suite/utils/bootrom_dumper.gb` (64 KiB, declares 32 KiB). None is smaller.
- Seven declare the RAM size `$01`, all with type `$03`: `bootrom_dumper.gb` and six of Gambatte's.
- Two of Blargg's, `halt_bug.gb` and `interrupt_time.gb`, declare MBC1+RAM with no RAM.

## Scope

In: `Cartridge`, `Cartridge::Header`, `Cartridge::Type`, `Cartridge::Loader`, their errors, and a rake task that prints
a header.
Out: mappers (plans 02, 08, 17), saves (plan 20), the licensee, SGB and destination fields, `.zip` files.

## Design notes

- `Header` is a frozen `Data`: it is read once, off the hot path.
- The cartridge type becomes a mapper name and a set of features through a table with one row per documented code.
- Refused with a clear message: a file shorter than the header, a file without the logo, a file shorter than the declared
  ROM, an unknown cartridge type, an unknown ROM or RAM size.
- The errors are `Cartridge::InvalidImage` (not a Game Boy ROM), `Cartridge::UnsupportedHeader` (an unknown code) and
  `Cartridge::TruncatedImage`. A file that cannot be read raises Ruby's own `Errno` error.
- The ROM is an `Array` of Integer ([inherited findings](../docs/inherited-findings.md)).
- `Cartridge#inspect`, `#to_s` and `#pretty_print` are short: the default ones would print every byte of the ROM.

## Decisions

Settled with the user on 2026-12-23.

1. **A wrong logo is refused; a wrong header checksum is only a warning.** The real console locks up on both
   ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)), but we skip its boot ROM. The logo is the
   only signature of the format: the byte `$0147` of 13 text files of this repository is a space, which means MBC6.
2. **`.zip` files are not opened**, for now: it would make `rubyzip` a dependency of the shipped gem (architecture
   decision 19).
3. **The rake task takes the path only from `ROM=`.** Rake splits the arguments in brackets at commas, and dumps often
   have commas in their names.
4. **Only the top half of the logo is compared**, `$0104-$011B`. The DMG checks all of it, the CGB only that half
   ([Nintendo logo](https://gbdev.io/pandocs/The_Cartridge_Header.html#0104-0133--nintendo-logo)), so an
   ordinary cartridge that some console would start is never refused. Some cartridges start with another logo, because
   their own hardware swaps it while the console reads it
   ([Bypass](https://gbdev.io/pandocs/Power_Up_Sequence.html#bypass)). Their dumps may be refused.
5. **The RAM size `$01` is 2 KiB.** The sources disagree. Pan Docs calls it unused, says that unofficial documents list
   it as 2 KiB, and that no such chip was ever used. [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/mbc.c)
   gives it 2 KiB. Plan 08 looks at it again, when these ROMs run.
6. **The header is read as it is.** `ram_size` is what `$0149` declares, even if it contradicts the type.
7. **The title ends at the first `$00`**, within 16 bytes, or 15 if bit 7 of `$0143` is set. The manufacturer code
   (`$013F-$0142`) is not split from it, because nothing in the header says whether it is there. A byte that cannot be
   printed is shown as `?`.
8. **The core prints nothing.** `Header#checksum_valid?` answers, and the caller warns.
9. **A documented mapper loads even if we do not have it yet.** `Mappers.build` refuses it (plan 02).
10. **The ROM sizes `$52` to `$54` are refused.** Pan Docs lists them as likely inaccurate, and knows no ROM that uses
    them.
11. **MMM01 cartridges are read wrong, on purpose for now.** Their real header is in the last 32 KiB of the ROM
    ([MMM01](https://gbdev.io/pandocs/MMM01.html)), and we read the one of the first game. The mapper is in the backlog.

## Tasks

- [x] `Bits.wrap_to_byte`, which the checksum needs
- [x] `Cartridge::Type`: one example per row of the table
- [x] `Cartridge::Header`: each field, one example per row of the tables
- [x] `Cartridge::Loader` and its errors
- [x] `rake rom:header ROM=<path>`
- [x] Record the reference games' headers in `docs/reference-games.md`: mapper, sizes, flags and SHA-256, never the ROM

## Acceptance criteria

- [x] Every ROM of the test collection loads.
- [x] The headers of the dumps present in `roms/` are recorded, and the later plans that assume a mapper agree with
  them.
- [x] An empty, truncated, missing or text file gives a message, not a backtrace.
- [x] The task works with a file name that has commas, parentheses and brackets.

## What was done

- `Cartridge::Loader.from_file(path)` gives a `Cartridge`, with its `header` and its `rom`, a frozen `Array` of bytes.
  `from_bytes` does the same for a `String`.
- `Cartridge::Header` has the title, the Color support, the type, the sizes and `checksum_valid?`. `Cartridge::Type` has
  the mapper and the features of the 28 documented codes.
- `bundle exec rake rom:header ROM='roms/<file>'` prints a header, and the reference games' are in
  [`docs/reference-games.md`](../docs/reference-games.md).
- The 4510 ROMs of the test collection load, in a slow example. The dumps have an example each, pending in CI.
- `spec/support/rom_image.rb` builds small ROM images for the specs of later plans.
- The architecture's Known gaps gained two entries: headers that a console would refuse, and MMM01 cartridges.
- From this plan on, the user reads the diff on the pull request (`CLAUDE.md`).

## References

[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html), [MBCs](https://gbdev.io/pandocs/MBCs.html),
[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[SameBoy's `mbc.c`](https://github.com/LIJI32/SameBoy/blob/master/Core/mbc.c)

## Manual test

1. Put your dumps in `roms/` and run `bundle exec rake rom:header ROM='roms/<file>'` for each. Expected: title, mapper,
   sizes and flags.
2. Run it on a text file: `bundle exec rake rom:header ROM=README.md`. Expected: one sentence saying it is not a Game Boy
   ROM.

## Jargon

- **Header**: the cartridge's identity card.
- **Dump**: a copy of a cartridge's contents in a file.
- **Checksum**: a sum over some bytes that shows whether one of them changed.
