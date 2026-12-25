# 27 — DMG games on the Color

**Status:** pending
**Depends on:** [26](26-cgb-palettes-and-attributes.md)
**Loop:** plan loop, correctness loop

## Goal

Run original Game Boy games on `Cgb` in Non-CGB mode, with the colours the real console chooses.

## In plain words

When you put an old cartridge in a Color, it paints the game with a few colours chosen from a list, by the game's name.
We do the same, as an option.

## Context

- The choice of palettes from the licensee, the title's checksum and its fourth letter:
  [Compatibility palettes](https://gbdev.io/pandocs/Power_Up_Sequence.html). The page points to the tables themselves.
- Plan 25 made the mode, its registers, its state after boot, and `--model cgb`. In the games of Nintendo B has the sum
  of the title after boot, and H and L may depend on it ([CPU
  registers](https://gbdev.io/pandocs/Power_Up_Sequence.html)): that waits here.
- Plan 26 gave this mode the moments of the Color, in greys. `Cgb::NonCgbMode.renderer` builds its picture with the
  mixer of the DMG, whose tables of colours are what changes here.
- In this mode BGP, OBP0 and OBP1 index the Color's palettes, and objects follow the DMG's order.
- The suites' pictures for this mode use one fixed set of colours
  ([notes](https://github.com/c-sp/game-boy-test-roms/blob/master/src/howto/blargg.md)). They are `BACKGROUND_COLOURS`
  and `OBJECT_COLOURS` of `TestRoms::PictureColours::Shades`, which today takes them for shades. Then it can compare
  colours.

- What a program writes to BGPI, BGPD, OBPI and OBPD in this mode is lost today, and the sources do not agree on what
  should happen ([known gaps](../docs/architecture.md#known-gaps)).

## Scope

In: the palette choice, what the sum of the title changes in the CPU after boot, and `--palette` to pick another.
Out: changing palettes with the buttons during the boot animation (plan 33 may).

## Design notes

The tables come from SameBoy's open boot ROM source (Expat licence), credited in the file.

The title's checksum adds the 16 raw bytes of the ROM, not `header.title`, which ends at the first `$00` (plan
01, decision 7).

## Tasks

- [ ] The registers B, H and L after boot, which depend on the title
- [ ] The palette tables and the choice
- [ ] The option, and its line in the README

## Acceptance criteria

- [ ] The pictures for the CGB of `cpu_instrs`, dmg-acid2 and `mbc3-tester` match.
- [ ] Pokémon Red runs in colour, with the palette that the tables give for its title.

## Open decisions

None yet.

## References

[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html),
[SameBoy boot ROMs](https://github.com/LIJI32/SameBoy/tree/master/BootROMs)

## Manual test

1. Run `bundle exec exe/ruby-gbc roms/<Pokémon Red> --model cgb`. Expected: the game in colour.
2. Run it without the option. Expected: greys, as before.

## Jargon

- **Non-CGB mode**: the Color behaving like the original.
