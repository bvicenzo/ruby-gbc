# 02 — Bus and clock

**Status:** pending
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
- ruby-nes charges cycles per instruction. That does not agree with the SM83, whose instructions access memory on
  several of their cycles, so it is not reused (architecture decision 6).

## Scope

In: `Bus`, work RAM with its echo, high RAM, the mapper interface with `Mappers::RomOnly`, unmapped I/O, the clock.
Out: VRAM and OAM (plan 10), the devices behind the I/O registers, OAM DMA (plan 13), bank switching (plan 08).

## Design notes

- `read(address)`, `write(address, value)` and `idle` each add `@dots_per_machine_cycle` to `@elapsed_dots`. Double
  speed changes that one variable.
- Decoding is a `case` on the address's high bits, the common ranges first. The I/O page goes through a table of 128
  entries, one device per register, so a missing device needs no test: `Bus::Unmapped` answers `$FF`.
- Work RAM is read through a table of window offsets from the start, so the CGB's banks only change a table (plan 25).
- A mapper answers `read_rom`, `write_rom`, `read_ram` and `write_ram`. Without RAM, reads return `$FF`.
- `Mappers.build` refuses, with one sentence, a mapper that the header may name but that we do not have yet: such a
  cartridge loads (plan 01, decision 9).
- Specs can plug a flat 64 KiB memory in place of the bus, because the sm83 cases assume one.

## Tasks

- [ ] `Bus`: each range, its edges and the echo
- [ ] `Bus::Unmapped` and the I/O table
- [ ] `Mappers::RomOnly` and `Mappers.build(cartridge)`
- [ ] The clock: accesses, idle cycles, both speeds
- [ ] `FlatBus` in `spec/support/`, with the same interface and a log of accesses

## Acceptance criteria

- [ ] Every range of the memory map has an example at both edges.
- [ ] A write to `$C000` is read at `$E000`, and the other way round.
- [ ] Reads and writes allocate nothing, checked with `ObjectSpace.count_objects` or `GC.stat`.

## Open decisions

1. Whether the access falls at the start or at the end of its machine cycle. Recommendation: advance the clock first, so
   the access falls at the end, and let `mem_timing` and Mooneye confirm it in plans 06, 07 and 14.
2. The initial contents of RAM, random on the hardware
   ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)). Recommendation: zeros, so runs are
   reproducible.

## References

[Memory Map](https://gbdev.io/pandocs/Memory_Map.html), [No MBC](https://gbdev.io/pandocs/nombc.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 2, 3 and 6,
[inherited findings](../docs/inherited-findings.md)

## Manual test

1. Run `bin/console` and build a bus from a test ROM, as shown in the plan's "What was done". Expected:
   `bus.read(0x0104)` is `$CE`, the first byte of the logo, and the clock has gone up by 4.

## Jargon

- **Echo RAM**: a range of addresses that shows the same memory as another.
- **Machine cycle**: the time of one memory access.
