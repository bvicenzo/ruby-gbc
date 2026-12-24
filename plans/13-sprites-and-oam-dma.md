# 13 — Sprites and OAM DMA

**Status:** in progress (base d5728b4)
**Depends on:** [12](12-window.md)
**Loop:** plan loop, correctness loop

## Goal

Objects on the screen: the search, the limit of 10 per line, both sizes, flips, priorities, and the DMA that fills their
table.

## In plain words

Characters, bullets and cursors are objects, which most people call sprites: small images that move freely over the
background. The console draws at most ten on a line and has rules for which one is in front.

The table with their positions, OAM, has to be filled in a hurry, while the PPU is not reading it. So the console has a
machine that copies the 160 bytes by itself, the OAM DMA. While it works, it keeps the wires to the memories busy, and
the CPU can use only a small memory of its own.

## Context

- [OAM](https://gbdev.io/pandocs/OAM.html): positions, attributes, the first 10 in memory order, and on the DMG the
  smaller X in front. The priority among objects is resolved before the background's.
- [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html): 160 machine cycles. On the DMG the CPU can reach only high
  RAM meanwhile.
- dmg-acid2 draws a face in which each feature fails for one rule
  ([dmg-acid2](https://github.com/mattcurrie/dmg-acid2)).

## Scope

In: `Ppu::ObjectSearch`, `Ppu::ObjectLine`, the mixing, `OamDma` with its conflicts.
Out: the time objects add to mode 3 (plan 14), and with it what a write in the middle of a line does to them; the CGB's
priorities (plan 26); OAM corruption (backlog).

## How a line gets its objects

1. **The search.** In mode 2 the PPU looks at one object every 2 dots, from the dot 3 of the line on. The first 10 whose
   rows include the line are kept, the ones out of the sides of the screen too.
2. **The object line.** The rows of those objects are laid over each other, from the last in priority to the first. A
   transparent pixel leaves what is under it. Each pixel keeps its colour number, its palette, and whether the
   background goes over it.
3. **The mixing.** When a pixel of the background comes out, the object's pixel takes its place, if there is one, if the
   objects are on in LCDC, and if it does not have to stay behind a background that is not of the colour number 0.

## How the DMA goes

The machine cycles are counted from the one in which the program writes to `$FF46`, which is the 0.

| Machine cycle | What happens |
|---|---|
| 1 | Nothing yet: the CPU still reads the old OAM. If another DMA was running, it copies one more byte, already from the new place |
| 2 to 161 | One byte is copied in each. OAM reads as `$FF` and ignores writes, and the PPU finds no objects |
| 162 | OAM is free again |

- **The conflict.** Video RAM has wires of its own; the cartridge and work RAM share the others. An access to the wires
  that the DMA is using does not get to the memory. A read gives the byte that is being copied. A write spoils that
  byte: OAM gets the CPU's byte, or, if the source is work RAM, the bits that both have on.
- **HALT stops it.** The DMA waits while the CPU is at rest, from the second machine cycle on.

## Design notes

- The search is done once per line, when the line starts to be drawn, or at the first write that could change it. A
  line with no objects costs one test for each tile, and in the others only the tiles under an object go dot by dot.
- Nobody can see a byte before the others while the DMA runs, and nothing can change its source. So the 160 bytes are
  copied at once, when it starts, and a write in conflict changes one of them afterwards.
- The bus asks one boolean in each access, whether a DMA is running. The plan wanted no test at all; in a prototype the
  test cost nothing that could be measured, and the alternatives were harder to read.

## Tasks

- [x] The search: limits, both sizes, the 8 × 16 tile rule
- [x] The object line: flips, transparency, order
- [x] Mixing with the background and window
- [x] `OamDma`: timing, conflicts, restart

## Acceptance criteria

- [x] dmg-acid2 matches the DMG picture. **Milestone M3.**
- [x] Mooneye's `oam_dma_start`, `oam_dma_timing`, `oam_dma_restart`, `oam_dma/basic`, `oam_dma/reg_read` and
      `bits/mem_oam` pass, and `manual-only/sprite_priority` matches its picture.
- [x] Mooneye's 13 CPU timing ROMs that use a DMA pass: `add_sp_e_timing`, `call_timing`, `call_timing2`,
      `call_cc_timing`, `call_cc_timing2`, `jp_timing`, `jp_cc_timing`, `ld_hl_sp_e_timing`, `push_timing`,
      `ret_timing`, `ret_cc_timing`, `reti_timing` and `rst_timing`.
- [x] GBMicrotest's `dma_0x*`, `dma_timing_a` and `poweron_dma_000` pass.
- [x] Both drawing paths agree with objects at every X.
- [x] No picture of plans 11 and 12 changes, and neither drawing nor the DMA allocates anything.

## Decisions

1. **The PPU finds no object while the DMA runs**, as Pan Docs says for most revisions. What the PPU reads if the DMA
   runs in mode 3 is a gap: it depends on the dot in which each object is read, which comes with plan 14.
2. **A write in conflict never gets to a memory**, as in the
   [Gambatte emulator](https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/memory.cpp)
   (`nontrivial_write`). SameBoy writes it to the address that the DMA is reading, when that is in ROM or video RAM. The
   ROMs of Gambatte in `oamdma` decide: in a prototype, 43 more of them failed with SameBoy's rule, most of them
   `*_busypush*`, than with Gambatte's.
3. **HALT stops the DMA**, though Pan Docs does not say it. SameBoy and Gambatte do it, and Gambatte's
   `oamdmasrc80_halt_*` measure it. They write their answer on the screen and have no picture to compare, so they were
   run by hand, and the suite has examples of its own.
4. **Mooneye's `oam_dma/sources-GS` waits for plan 17**, because its cartridge has an MBC5.

## What was done

- The picture has its objects, and `dmg-acid2` is identical to its picture: **milestone M3**.
- The OAM DMA has its conflicts with the CPU. The 13 ROMs of Mooneye that measure the CPU with it pass, and 354 of the
  393 of Gambatte. Each of the others waits for the length of mode 3, for the joypad, or for work RAM that no program
  wrote.
- What chooses the colour of a pixel left the renderer for `Ppu::PixelMixer`, a class of its own.
- The first way of writing the search cost 0.8 ms in every frame, and was replaced
  ([benchmarks](../docs/benchmarks.md#the-objects)).

## References

[OAM](https://gbdev.io/pandocs/OAM.html), [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html),
[dmg-acid2](https://github.com/mattcurrie/dmg-acid2),
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite),
[SameBoy](https://github.com/LIJI32/SameBoy/tree/master/Core),
[Gambatte's test ROMs](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='dmg-acid2/dmg-acid2.gb'`. Expected: "identical", and a smiling face in
   the PNG under `tmp/pictures/`.

## Jargon

- **DMA**: a copy made by the hardware without the CPU.
- **Conflict**: two parts of the console that want the same wires at the same time.
- **Transparent**: colour 0 of an object, through which the background shows.
