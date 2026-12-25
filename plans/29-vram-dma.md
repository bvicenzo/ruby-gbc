# 29 — VRAM DMA

**Status:** in progress (base 6c46f06)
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
Also in: the interrupt of LYC on the Color, one dot later (decision 7).
Out: sources that Pan Docs marks as untested.

## Design notes

The next HBlank is a deadline only while an HDMA runs. Each block forces the PPU to draw up to it.

## Tasks

- [ ] The interrupt of LYC, one dot later
- [ ] The CPU gives the bus up to a copy, with the next opcode already read
- [ ] GDMA
- [ ] HDMA: blocks, cancelling, LCD off
- [ ] `HALT`, `STOP` and the change of speed
- [ ] The OAM DMA that runs during a copy
- [ ] Both speeds

## Acceptance criteria

- [ ] SameSuite's `dma` ROMs pass: `gbc_dma_cont`, `gdma_addr_mask`, `hdma_lcd_off`, `hdma_mode0`.
- [ ] Gambatte's ROMs with a VRAM DMA pass, all but those that are known gaps.
- [ ] The digests of the four games do not change, and they are not slower.

## Decisions

They were taken with a prototype, run against the four ROMs of SameSuite and the 250 of Gambatte that use this DMA. It
passed 253 of the 254.

1. **The CPU stops for a copy, and the clock goes on.** Two dots pass for each byte, at both speeds: 32 dots for a block
   of 16. That is the 8 µs of Pan Docs. So the timer, the picture and the sound see the time pass with no code for it.
2. **A copy starts between two instructions, when the CPU has already read the next opcode.** The CPU of the hardware
   reads the opcode of an instruction while it ends the one before. The copy comes after that read, and one more machine
   cycle passes when the CPU goes on. A program that runs from the memory being copied to can tell: Gambatte's
   `dma/hdma_pc_7ffe` does. So the CPU can hold an opcode that it has read. The defect of `HALT`, which reads a byte
   twice, becomes the same thing: an opcode that is held while the program counter stays where it was.
3. **The DMA is one more device with a deadline**: the next mode 0 while an HDMA runs, and "now" when a copy has been
   asked for. The console looks at it only where it already looks at the deadlines, so a game that does not use it pays
   nothing.
4. **An HBlank for the DMA goes from 2 dots after the end of mode 3 to the first dot of the next line**, as in Gambatte
   (`isHdmaPeriod` in `video.cpp`). An HDMA that starts in it copies its first block at once.
5. **A CPU at rest gets no copy.** In `HALT`, and in the pause of a change of speed, a block waits. When the CPU wakes
   up, it is copied if the rest began outside an HBlank and ends inside one, or if the copy was about to start when the
   CPU went to rest. In the second case the CPU held the next opcode, so an interrupt waits for one more instruction.
   Pan Docs says only that the transfer stops in `HALT`; the rest is in SameBoy (`allow_hdma_on_wake`) and Gambatte
   (`haltHdmaState_`).
6. **An OAM DMA that runs during a copy loses its own bytes.** What the copy reads goes to OAM, at the low byte of its
   address. The place in OAM whose turn it was should also keep what it had. Ours gets its byte, because all are copied
   at the start: a known gap, which no ROM sees.
7. **The interrupt of LYC on the Color comes one dot after ours.** The ROMs of this plan that change the speed showed
   it, and a CPU that is always in step with the PPU hardly sees the difference, because it looks only every 4 dots. For
   that dot nothing is compared, so the wire of STAT is low between the interrupt of LYC and that of the next mode. Of
   the 1230 ROMs of Gambatte about STAT and LYC on the Color, 1142 passed before and 1176 pass now: 41 more pass, and 7
   that passed do not. Those 7 are a known gap. Two of them stay at normal speed, and write to LYC in the last dots
   before the line that LYC asks for.
8. **After a program gives an HDMA up, `VDMA_LEN` says the length that the program wrote.** Pan Docs says that it is how
   many blocks were left. SameBoy and Gambatte agree with each other, and not with it. No test ROM that we found judges
   it, so this is a known gap until one does.

## References

[VDMA](https://gbdev.io/pandocs/VDMA.html), [SameSuite](https://github.com/LIJI32/SameSuite)

## Manual test

1. Run `MODEL=cgb bundle exec rake test_roms:run ROM='same-suite/dma/hdma_mode0.gb'`. Expected: "The ROM passed".
2. Run `bundle exec exe/ruby-gbc roms/<Pokémon Crystal>`. Expected: the introduction and the first screens, with every
   picture whole.

## Jargon

- **DMA**, direct memory access: a circuit that copies memory with no help from the processor.
- **GDMA**, general-purpose DMA: the whole copy at once, while the processor waits.
- **HDMA**, HBlank DMA: 16 bytes at the end of each line.
- **HBlank**: the pause at the end of each line.
- **Block**: the 16 bytes that are copied together, which are one tile.
- **Opcode**: the first byte of an instruction, which says which one it is.
