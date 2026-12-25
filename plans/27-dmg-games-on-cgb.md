# 27 — DMG games on the Color

**Status:** done (2026-12-25)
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
  ([notes](https://github.com/c-sp/game-boy-test-roms/blob/master/src/howto/blargg.md)). They are those that the boot
  ROM gives to a game that it does not know. Until this plan `TestRoms::PictureColours` took them for shades.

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

- [x] The registers B, H and L after boot, which depend on the title
- [x] The palette tables and the choice
- [x] The option, and its line in the README

## Acceptance criteria

- [x] The pictures for the CGB of dmg-acid2, of `palettely` and of `sprite_priority`, and the 24 of Mealybug that
      matched in shades, match in colours (decision 7).
- [x] Pokémon Red runs in colour, with the palette that the tables give for its title.

## Decisions

1. **The original stays the default for its own games**, and `--model cgb` gives them colours. It is what most of these
   games were drawn for, and the user knows the option.
2. **`--palette` takes the name of the buttons** that who plays holds on the real console while the logo is on the
   screen: `up`, `up+a`, `up+b`, and so on, 12 in all. It is an error on any other console than the Color with a game of
   the original, because there it would do nothing.
3. **The palettes come from the open boot ROM of SameBoy** (Expat licence, credited in the file), turned into Ruby by a
   script and not by hand, and compared again by another. Four of its sets start in the middle of a palette, to save
   room in the ROM. Here those are three more rows of the table.
4. **A model builds its own picture** (`picture`), as it builds its renderer (decision 42 of the architecture).
   `Console` takes `colours`, and only the model knows what they are: four shades on the DMG, a `CompatibilityPalettes`
   in Non-CGB mode, nothing in CGB mode. `Ppu::Picture` gets one list of shades for the background and one for each
   palette of the objects, so the code of each dot stays as it was.
5. **BGPI and OBPI can be written in Non-CGB mode, and BGPD and OBPD do nothing**, as in SameBoy. Pan Docs says that the
   indexes always read `$FF`, but Mooneye's `boot_hwio-C`, verified on the console, reads `$C8` and `$D0`. On the
   colours the sources still disagree: Pan Docs says that BGPD works as always, but for the index, which does not move
   on. SameBoy ignores the writes, because of what a damaged ROM of Game & Watch Gallery 2 does on a real Color, and
   says itself that a test ROM is missing. We follow SameBoy, and it is a known gap.
6. **The logo stays in the tile map only for the titles with the sums `$43` and `$58`**, of Nintendo, as Pan Docs says.
   The tiles are there for every game: Mealybug's pictures show one of them. Plan 26 (decision 8) had left both.
7. **Two pictures of the first list of criteria cannot match here.** `cpu_instrs` doubles the speed of the Color, so it
   waits for plan 28. The picture of `mbc3-tester` has a green, `#7BFF4A`, that is not the `#7BFF31` of the notes of its
   own suite; all the other pixels match. No picture is edited, so it is recorded as one that cannot pass.
8. **With the LCD off the screen is white whatever the palette**, as in SameBoy.

## References

[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html),
[SameBoy boot ROMs](https://github.com/LIJI32/SameBoy/tree/master/BootROMs)

## What was done

`Cgb::CompatibilityPalettes` chooses the colours from the header, with tables generated from SameBoy's boot ROM. The
models build the picture, so `--model cgb` shows Pokémon Red in its reds, and `--palette` picks another choice. After
boot, B, H and L follow the title. The pictures of the test ROMs for this mode are compared by their colours: all those
that matched in shades match, and [two of other suites cannot](../docs/test-roms.md). What is left to know, about BGPD
and OBPD, is a [known gap](../docs/architecture.md#known-gaps).

## Manual test

1. Run `bundle exec exe/ruby-gbc roms/<Pokémon Red> --model cgb`. Expected: the game in colour.
2. Run it without the option. Expected: greys, as before.
3. Run it with `--model cgb --palette left`. Expected: blues, with red and green objects.
4. Run it with `--palette left` alone. Expected: an error that says to use `--model cgb`.

## Jargon

- **Non-CGB mode**: the Color behaving like the original.
- **Compatibility palettes**: the colours that the Color gives to a game that has none.
- **Checksum of the title**: the sum of its 16 bytes, by which the Color knows a game.
- **Licensee**: who published the game, a code in the header. Only the games of Nintendo get colours of their own.
