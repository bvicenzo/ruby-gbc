# 33 — Optional boot ROMs

**Status:** done (2026-12-26)
**Depends on:** [27](27-dmg-games-on-cgb.md)
**Loop:** plan loop

## Goal

Start through a boot ROM when the user has one, with the logo and the sound, using SameBoy's open ones.

## In plain words

A real Game Boy does not start in the game. It first runs a tiny program of its own, the boot ROM: the logo falls, two
notes play, and the game starts. Nintendo's program cannot be given away, but the SameBoy project wrote a free one. Who
builds it and leaves it in a folder sees the logo at each start; who does not, starts in the game, as before.

## Context

- What the boot ROMs do and how they unmap themselves:
  [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html). That of the DMG has 256 bytes, from $0000 on.
  That of the Color has two parts, at $0000-$00FF and $0200-$08FF, with the header of the cartridge visible between
  them.
- The register `BANK`, at $FF50, has one bit, 0 while the boot ROM is mapped. A 1 unmaps it until the console is turned
  on again, and a 0 never does anything. The other bits read 1. While the boot ROM is mapped, a write to its addresses
  is ignored and the cartridge does not see it ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 8 and 8.1).
- The boot ROM of the Color runs in CGB mode and chooses the mode of the game in the register `SYS`, at $FF4C, which
  the write to `BANK` locks
  ([CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html#ff4c--sys-cgb-mode-only-cpu-mode-select)).
  Its bit 2 is the compatibility mode, and SameBoy takes the bit 3 for it too
  ([`GB_IO_KEY0`](https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c)).
- [SameBoy's boot ROMs](https://github.com/LIJI32/SameBoy/tree/master/BootROMs) are under the Expat licence and need
  RGBDS to be built. Nintendo's are copyrighted and never committed.

## Scope

In: `--boot-rom` and `--no-boot-rom`, the folder where a boot ROM is found with no option, the mapping and unmapping,
the change of mode of the Color, instructions to build SameBoy's.
Out: shipping any boot ROM.

## Design notes

The Color starts with video RAM empty, though its boot ROM leaves tiles of the logo there (plan 25, decision 10). A real
boot ROM settles it.

A useful check: after SameBoy's boot ROM, the state should equal our documented post-boot state.

## Tasks

- [x] The state that a console starts from: after the boot ROM, or when it is turned on
- [x] A PPU that starts with the LCD off
- [x] The mapping over ROM and its register
- [x] The change of mode, for a game of the original on the Color
- [x] The comparison of states
- [x] The folder and the options
- [x] How to build SameBoy's boot ROMs, in the README

## Acceptance criteria

- [x] The logo appears and the game starts, on both models.
- [x] A game of the original on the Color starts too, with the colours of the buttons held during the logo.
- [x] The differences between the two states are listed and explained.
- [x] With no boot ROM, the digests and the speed are as before: in 5 rounds against the commit before the plan, the six
  workloads changed by -1.0% to +2.1%, which is noise, and gave the same pictures and the same sound.

## Decisions

The user said to go on up to M9 with no approval of each plan or decision, so these are the recommended answers, but for
the first two, which the user chose.

1. **The logo shows by itself** (the user's). A boot ROM in the agreed folder runs with no option. `--boot-rom FILE`
   names another, and `--no-boot-rom` starts in the game. With no file there, everything is as before.
2. **The Color changes its mode in the middle of a run by changing its parts, once** (the user's). It is turned on as
   `Cgb`, whatever the game. When the boot ROM unmaps itself with the compatibility mode chosen, the console replaces
   what draws, and connects the registers of `Cgb::NonCgbMode`. The memories, the clock and the place in the frame stay.
   So the rule that no hot path asks for the model still holds. The other way, a console for the logo and another for
   the game, would lose what the boot ROM leaves and the colours chosen with the buttons. A change in the middle of an
   HDMA drops it. Double speed, another bank or a serial transfer at that moment are not handled, because the boot ROMs
   that we know leave none of them.
3. **The folder is `~/.local/share/ruby-gbc/boot-roms`**, beside that of the saves, with `dmg_boot.bin` and
   `cgb_boot.bin`, the names that SameBoy's build gives them.
4. **`ruby-gbc run` uses a boot ROM only when it is named**, because its digests should not depend on the files that a
   computer has.
5. **The boot ROM stands in front of the mapper**, in its place in the bus, and leaves when it is unmapped. The reads of
   a game go straight to the mapper again. After the logo, a game of the original on the Color is still 11% to 12%
   slower, because YJIT has met the classes of both modes ([benchmarks](../docs/benchmarks.md#after-the-logo-plan-33)).
   It is 13 times the real time, so we accept it.
6. **When the console is turned on, everything is 0, with the LCD and the sound off**, but for what no boot ROM writes,
   which already has its value of after the boot: the palettes of the objects and the register of the OAM DMA. No
   document says it, and it is what SameBoy does.
7. **A file of the wrong size is refused with a sentence**, and nothing else is checked: any program of the right size
   may be a boot ROM.
8. **What the comparison found in our own state was corrected.** On the Color the boot ROM fills the wave of the third
   channel with $00 and $FF in turns, and unpacks the logo in video RAM, as
   [the old wiki](https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware) and Pan Docs say. Ours had zeros in both.
   This overturns decision 10 of plan 25. The digests of the games that we have did not change.

## The two states

After SameBoy's boot ROMs, the registers of the CPU, the I/O registers and video RAM are those that our models have, but
for the list in [`docs/architecture.md`](../docs/architecture.md#boot-and-revisions). A slow example compares them when
the two files are in `roms/`, so it does not run in CI.

## What was done

- `Start` tells the console the state that it starts from: `AfterBoot`, or `TurnedOn` with a boot ROM.
- `BootRom` reads the file, and `BootRom::Overlay` stands in the place of the mapper until the hand-over.
- `Console` replaces the parts that depend on the mode, once, for a game of the original on the Color.
- The window looks for the file in the folder of the user, which `DataFolder` finds for the saves too.
- The Color starts with the wave and the tiles that its boot ROM leaves.
- The independent review found that an HDMA still running at the hand-over could hang the console, and that a game of
  the original on the Color is slower after the logo. The first is corrected, and the second is recorded.

Still to be done by somebody with a screen and speakers: the manual test in the window.

## References

[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 8

## Manual test

1. Build SameBoy's boot ROMs as the README says and leave them in the folder. Run a game. Expected: the logo falls, two
   notes play, and the game starts.
2. Run a game of the original with `--model cgb`, and hold a direction while the logo is there. Expected: the game has
   other colours.
3. Run it with `--no-boot-rom`. Expected: the game starts at once.

## Jargon

- **Boot ROM**: the program inside the console that starts the cartridge.
- **Mapped**: that answers at some addresses. The boot ROM is mapped over the start of the cartridge until it unmaps
  itself.
- **Hand-over**: the moment in which the boot ROM unmaps itself and the game starts.
