# 02 — Bus and clock

**Status:** done (2026-12-23)
**Depends on:** [01](01-cartridge-and-header.md)
**Loop:** plan loop, correctness loop

## Goal

Decode the 16-bit address space, hold work RAM and high RAM, read a cartridge without a mapper, and keep the clock that
every later component follows.

## In plain words

The CPU only knows how to say "give me the byte at this address" or "put this byte there". The bus decides who answers.
It also keeps the time: each request takes the same small amount of time, and counting requests is how we know what time
it is.

## Context

- The map: [Memory Map](https://gbdev.io/pandocs/Memory_Map.html), summarised in
  [`docs/architecture.md`](../docs/architecture.md), § Bus.
- One machine cycle is 4 dots, or 2 in double speed ([Rendering](https://gbdev.io/pandocs/Rendering.html)); the CPU
  makes at most one memory access in each ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 6.1).
- A read that nothing answers gives `$FF`. Inside the console every line is raised to 1 before each read. On the
  cartridge's side resistors pull the lines to 1, but not at once, so bits that were 0 a moment before may still be seen
  as 0 ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 3.1 and 13.1). Pan Docs says "often `$FF`, but not
  guaranteed" ([MBC1](https://gbdev.io/pandocs/MBC1.html)). We always answer `$FF`.
- ruby-nes charges cycles per instruction. That does not agree with the SM83, whose instructions access memory on
  several of their cycles, so it is not reused (architecture decision 6).

## Scope

In: `Bus`, work RAM with its echo, high RAM, the table of devices with `Bus::Unmapped`, the clock at normal speed, the
mapper interface with `Mappers::RomOnly` and `Mappers::RomAndRam`.
Out: VRAM and OAM (plan 10), the devices behind the I/O registers and IE (plan 06 on), OAM DMA (plan 13), bank switching
(plan 08), the flat memory for the sm83 cases (plan 03), the switch to double speed (plan 28).

## Design notes

- `read(address)`, `write(address, value)` and `idle` each add `@dots_per_machine_cycle` to `@elapsed_dots`. Double
  speed will change that one variable.
- Decoding is a `case` on the address's 3 high bits, which split the space into 8 blocks of 8 KiB: ROM is blocks 0 to 3,
  VRAM 4, cartridge RAM 5, work RAM 6. Block 7 mixes the echo, OAM, the I/O registers and high RAM, and has a method of
  its own.
- Work RAM is read through a table of 4 window offsets, one per 4 KiB from `$C000`. The last two repeat the first two,
  so the echo needs no code of its own, and the CGB's banks only change the table (plan 25).
- The page `$FF00-$FFFF` goes through a table with one device per address, so a missing device needs no test:
  `Bus::Unmapped` answers `$FF`. The table covers the whole page, so IE, at `$FFFF`, is a device like the others. High
  RAM is an `Array` answered before the table.
- `Bus#connect(addresses, device)` puts a device in the table after the bus is built, because a device such as the timer
  needs the bus's clock. A device answers `read(address)` and `write(address, value)`.
- `Bus::Unmapped` also answers for VRAM, OAM and `$FEA0-$FEFF` until plan 10. For the last one `$FF` is provisional: out
  of the times when OAM is blocked, the DMG gives `$00`
  ([Memory Map](https://gbdev.io/pandocs/Memory_Map.html)).
- A mapper answers `read_rom`, `write_rom`, `read_ram` and `write_ram`, with the address the CPU used. Without RAM,
  reads return `$FF`.
- Cartridges with and without RAM are two classes, so no access tests whether there is RAM.
- `Mappers.build` refuses, with one sentence, a mapper that the header may name but that we do not have yet: such a
  cartridge loads (plan 01, decision 9).

## Decisions

Settled with the user on 2026-12-23.

1. **An access falls at the end of its machine cycle**: the clock advances first. In
   [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), figures C.9 and C.10, a read is sampled in the last quarter of
   the cycle and a write happens in its second half. The figures show the bus of the cartridge and of work RAM; we
   assume the same for the registers. `mem_timing` and Mooneye confirm it in plans 06, 07 and 14.
2. **RAM starts with zeros**, so runs are reproducible. On the hardware it is random
   ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)).
3. **The cartridge types `$08` and `$09` get 8 KiB of RAM**, the whole window, whatever size the header declares.
   [Pan Docs](https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type) says that no licensed cartridge
   uses them and that their exact behaviour is unknown, and [No MBC](https://gbdev.io/pandocs/nombc.html) that up to
   8 KiB could be connected. No test ROM uses them, so nothing judges this: it is a known gap.
4. **The flat memory moves to plan 03 and the switch to double speed to plan 28**, beside the code that uses them.
5. **`Bus#connect` refuses an address where no device could answer**, with an `ArgumentError`: outside `$FF00-$FFFF`, or
   in high RAM. Only our own code calls it, so a wrong address is a mistake to show at once. Decided while implementing.

## Tasks

- [x] `Mappers::RomOnly` and `Mappers::RomAndRam`
- [x] `Mappers.build(cartridge)`
- [x] `Bus::Unmapped`
- [x] `Bus`: the clock, each range, its edges, the echo, and `connect`
- [x] A check in `spec/support/` that a piece of code allocates nothing

## Acceptance criteria

- [x] Every range of the memory map has an example at both edges.
- [x] A write to `$C000` is read at `$E000`, and the other way round.
- [x] `read`, `write` and `idle` advance the clock by 4 dots, and a device that answers an access already sees it
  advanced.
- [x] A connected device answers for its addresses, `$FFFF` included, and the others still read `$FF`.
- [x] A cartridge whose mapper we do not have is refused with one sentence.
- [x] Reads and writes allocate nothing.

## What was done

- `Bus.new(mapper:)` answers `read`, `write` and `idle`, tells the time in `elapsed_dots`, and takes devices through
  `connect(addresses, device)`.
- `Mappers.build(cartridge)` gives a `Mappers::RomOnly` or a `Mappers::RomAndRam`, and raises `Mappers::Unsupported` for
  the rest.
- `Cartridge::Type#name` writes a type as the table of the documentation does. It came out of the report of
  `rake rom:header`, because the message of `Mappers::Unsupported` needs it too.
- `expect { ... }.to allocate_nothing`, in `spec/support/allocation_free_code.rb`, checks the rule of the hot paths.
- Memory sizes are written with `KIBIBYTE`, as in `8 * KIBIBYTE`, in the cartridge's header too.
- The architecture's Known gaps gained two entries: cartridges with RAM and no mapper, and what a read that nothing
  answers gives.

## References

[Memory Map](https://gbdev.io/pandocs/Memory_Map.html), [No MBC](https://gbdev.io/pandocs/nombc.html),
[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html),
[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 2, 3, 6 and 13, and appendix C,
[inherited findings](../docs/inherited-findings.md)

## Manual test

1. Run `bin/console` and type the lines below. If the file is missing, run `bundle exec rake test_roms:fetch` first.

   ```ruby
   cartridge = Ruby::Gbc::Cartridge::Loader.from_file('spec/fixtures/test_roms/dmg-acid2/dmg-acid2.gb')
   bus = Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
   bus.read(0x0104).to_s(16)
   bus.elapsed_dots
   ```

   Expected: `"ce"`, the first byte of the logo, and then `4`, the dots of one machine cycle.
2. Type `bus.write(0xC000, 0x12)` and then `bus.read(0xE000)`. Expected: `18`, which is `$12`, read through the echo.
3. Do step 1 with `spec/fixtures/test_roms/blargg/cpu_instrs/cpu_instrs.gb`. Expected: the second line fails with
   "cartridges of type MBC1 are not supported yet".

## Jargon

- **Echo RAM**: a range of addresses that shows the same memory as another.
- **Dot**: the unit of time of the emulator, about a quarter of a millionth of a second.
- **Machine cycle**: the time of one memory access.
- **Mapper**: the chip in a cartridge that decides which part of its memory the console sees.
