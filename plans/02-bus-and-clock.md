# 02 — Bus and clock

**Status:** in progress (base ca66f17)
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
- `Bus::Unmapped` also answers for VRAM and OAM until plan 10.
- A mapper answers `read_rom`, `write_rom`, `read_ram` and `write_ram`, with the address the CPU used. Without RAM,
  reads return `$FF`.
- Cartridges with and without RAM are two classes, so no access tests whether there is RAM.
- `Mappers.build` refuses, with one sentence, a mapper that the header may name but that we do not have yet: such a
  cartridge loads (plan 01, decision 9).

## Decisions

Settled with the user on 2026-12-23.

1. **An access falls at the end of its machine cycle**: the clock advances first. In
   [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), figures C.9 and C.10, a read is sampled in the last quarter of
   the cycle and a write happens in its second half. `mem_timing` and Mooneye confirm it in plans 06, 07 and 14.
2. **RAM starts with zeros**, so runs are reproducible. On the hardware it is random
   ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)).
3. **The cartridge types `$08` and `$09` get 8 KiB of RAM**, the whole window, whatever size the header declares.
   [Pan Docs](https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type) says that no licensed cartridge
   uses them and that their exact behaviour is unknown, and [No MBC](https://gbdev.io/pandocs/nombc.html) that up to
   8 KiB could be connected. No test ROM uses them, so nothing judges this: it is a known gap.
4. **The flat memory moves to plan 03 and the switch to double speed to plan 28**, beside the code that uses them.

## Tasks

- [ ] `Mappers::RomOnly` and `Mappers::RomAndRam`
- [ ] `Mappers.build(cartridge)`
- [ ] `Bus::Unmapped`
- [ ] `Bus`: the clock, each range, its edges, the echo, and `connect`
- [ ] A check in `spec/support/` that a piece of code allocates nothing

## Acceptance criteria

- [ ] Every range of the memory map has an example at both edges.
- [ ] A write to `$C000` is read at `$E000`, and the other way round.
- [ ] `read`, `write` and `idle` advance the clock by 4 dots, and a device that answers an access already sees it
  advanced.
- [ ] A connected device answers for its addresses, `$FFFF` included, and the others still read `$FF`.
- [ ] A cartridge whose mapper we do not have is refused with one sentence.
- [ ] Reads and writes allocate nothing.

## References

[Memory Map](https://gbdev.io/pandocs/Memory_Map.html), [No MBC](https://gbdev.io/pandocs/nombc.html),
[The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html),
[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 2, 3, 6 and 13, and appendix C,
[inherited findings](../docs/inherited-findings.md)

## Manual test

1. Run `bin/console` and build a bus from a test ROM, as shown in the plan's "What was done". Expected:
   `bus.read(0x0104)` is `$CE`, the first byte of the logo, and the clock has gone up by 4.

## Jargon

- **Echo RAM**: a range of addresses that shows the same memory as another.
- **Machine cycle**: the time of one memory access.
