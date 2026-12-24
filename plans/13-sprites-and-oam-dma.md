# 13 — Sprites and OAM DMA

**Status:** pending
**Depends on:** [12](12-window.md)
**Loop:** plan loop, correctness loop

## Goal

Objects on the screen: the search, the limit of 10 per line, both sizes, flips, priorities, and the DMA that fills their
table.

## In plain words

Characters, bullets and cursors are sprites: small images that move freely over the background. The console draws at
most ten on a line and has rules for which one is in front.

## Context

- [OAM](https://gbdev.io/pandocs/OAM.html): positions, attributes, the first 10 in memory order, and on the DMG the
  smaller X in front. Object priority is resolved before the background's.
- [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html): 160 machine cycles. On the DMG the CPU can reach only high
  RAM meanwhile.
- dmg-acid2 draws a face in which each feature fails for one rule
  ([dmg-acid2](https://github.com/mattcurrie/dmg-acid2)).

## Scope

In: `Ppu::ObjectSearch`, `Ppu::ObjectLine`, the mixing, `OamDma` with its conflicts.
Out: the time objects add to mode 3 (plan 14), the CGB's priorities (plan 26), OAM corruption (backlog).

## Design notes

- The search runs once per line. Its result is a preallocated line of 160 entries with a flag per tile column, so tiles
  with no object take the background-only path ([inherited findings](../docs/inherited-findings.md)).
- The DMA has a start and an end dot. While it runs, the bus answers the blocked ranges through another object, so the
  normal path has no extra test.
- The bytes are copied one per machine cycle as far as anything can observe; the plan checks which observations matter.

## Tasks

- [ ] The search: limits, both sizes, the 8 × 16 tile rule
- [ ] The object line: flips, transparency, order
- [ ] Mixing with the background and window
- [ ] `OamDma`: timing, conflicts, restart

## Acceptance criteria

- [ ] dmg-acid2 matches the DMG picture. **Milestone M3.**
- [ ] Mooneye's `oam_dma*`, `acceptance/oam_dma` and `bits/mem_oam` pass, and `manual-only/sprite_priority` matches its
  picture.
- [ ] Mooneye's 13 CPU timing ROMs that use a DMA pass: `add_sp_e_timing`, `call_timing`, `call_timing2`,
  `call_cc_timing`, `call_cc_timing2`, `jp_timing`, `jp_cc_timing`, `ld_hl_sp_e_timing`, `push_timing`, `ret_timing`,
  `ret_cc_timing`, `reti_timing` and `rst_timing`.
- [ ] Both drawing paths agree with objects at every X.

## Open decisions

1. What the PPU sees in OAM while a DMA runs. Recommendation: objects hidden on lines searched during it, as Pan Docs
   says for most revisions; the rest is a gap.

## References

[OAM](https://gbdev.io/pandocs/OAM.html), [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html),
[dmg-acid2](https://github.com/mattcurrie/dmg-acid2), [Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='dmg-acid2/dmg-acid2.gb'`. Expected: "identical", and a smiling face in the
   PNG under `tmp/`.

## Jargon

- **DMA**: a copy made by the hardware without the CPU.
- **Transparent**: colour 0 of a sprite, through which the background shows.
