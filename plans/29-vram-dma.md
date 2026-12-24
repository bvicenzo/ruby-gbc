# 29 — VRAM DMA

**Status:** pending
**Depends on:** [26](26-cgb-palettes-and-attributes.md), [28](28-double-speed.md)
**Loop:** plan loop, correctness loop

## Goal

The Color's fast copies into video memory, whole or 16 bytes at each HBlank.

## In plain words

Copying pictures with the processor is slow. The Color has a machine for that, which can also work a little at the end
of each line while the game goes on.

## Context

[VRAM DMA](https://gbdev.io/pandocs/VDMA.html): sources, destinations, times, cancelling, `HALT`, and starting with the
LCD off.

## Scope

In: GDMA and HDMA, the time they take from the CPU, their registers.
Out: sources that Pan Docs marks as untested.

## Design notes

The next HBlank is a deadline only while an HDMA runs. Each block forces the PPU to draw up to it.

## Tasks

- [ ] GDMA
- [ ] HDMA: blocks, cancelling, `HALT`, LCD off
- [ ] Both speeds

## Acceptance criteria

- [ ] SameSuite's `dma` ROMs pass: `gbc_dma_cont`, `gdma_addr_mask`, `hdma_lcd_off`, `hdma_mode0`.

## Open decisions

None yet.

## References

[VDMA](https://gbdev.io/pandocs/VDMA.html), [SameSuite](https://github.com/LIJI32/SameSuite)

## Manual test

1. Run `bundle exec rake test_roms:run ROM='same-suite/dma/gdma_addr_mask.gb'`. Expected: "Passed".

## Jargon

- **HBlank**: the pause at the end of each line.
