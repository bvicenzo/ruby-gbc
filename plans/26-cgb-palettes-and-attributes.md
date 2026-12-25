# 26 — CGB palettes and attributes

**Status:** done (2026-12-25)
**Depends on:** [25](25-cgb-model-and-banks.md)
**Loop:** plan loop, correctness loop

## Goal

The Color's picture: 8 + 8 palettes of 15-bit colours, tile attributes, and its priority rules.

## In plain words

Each tile now chooses its colours, can be mirrored, and can stand in front of the sprites. That is most of what makes a
Color game look like one.

## Context

[Palettes](https://gbdev.io/pandocs/Palettes.html) (palette memory, its index and its lock in mode 3),
[Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html) (attributes and the priority table),
[OAM](https://gbdev.io/pandocs/OAM.html) (order by position in memory), [LCDC](https://gbdev.io/pandocs/LCDC.html) (bit
0 changes meaning).

## Scope

In: palette memory, attributes, priorities, mid-line writes on the CGB, a colour correction option in the shader.
Out: DMG games on the Color (plan 27).

## Design notes

- Palette memory keeps the 15-bit colours the frame buffer needs, computed on write.
- The composer is the CGB's own object. The DMG's stays untouched.
- **What differs is a class of its own, which inherits from the DMG's.** The model builds the parts of its picture, so
  no part asks which console it is in.
- Colour correction is the frontend's business and off in tests.
- **The moments of the Color's picture are not those of the DMG.** Plan 25 runs the test ROMs on the Color with the
  timing of the DMG, and [the table](../docs/test-roms.md#how-many-pass) counts what fails: about LY, LYC and STAT, the
  window, and all the ROMs of the older Mooneye whose names end in `-C`. Known so far: the write to STAT that requests
  an interrupt by mistake exists only on the DMG
  ([Pan Docs](https://gbdev.io/pandocs/STAT.html#spurious-stat-interrupts)), and the mode 2 of the line 144 requests
  one a machine cycle before VBlank (Mooneye's `misc/ppu/vblank_stat_intr-C`).
- Mooneye's `boot_hwio-C` only lacks the registers of this plan: in Non-CGB mode `$FF68` reads `$C8` and `$FF6A` reads
  `$D0`, and `$FF69` and `$FF6B` read `$FF`.

## Tasks

- [x] Palette registers and lock
- [x] Attributes in both drawing paths
- [x] Priorities, a row of the table per example
- [x] Mealybug's CGB pictures: match, or a gap that names the revision
- [x] The moments of LY, LYC, STAT and the window on the Color: the ROMs pass, or a gap

## Acceptance criteria

- [x] cgb-acid2 matches. **Milestone M7.**
- [x] Mealybug's CGB results are recorded, with revisions C and D side by side.
- [x] The DMG digests are unchanged.

## Decisions

1. **The colours are shown as they are, and `--colour-correction` in the window imitates the screen of the Color.** The
   user can compare the two and change the default: it is one constant. **After M8 the user chose the correction as the
   default**, when the console is a Color; `--no-colour-correction` turns it off.
2. **The moments of the picture are those of the CPU CGB C, though the console is a CPU CGB E** (architecture, decisions
   12 and 43). The judges of the picture are of that revision: Gambatte's names with `cgb04c`, and 27 pictures of
   Mealybug against 20 of the revision D. The two are recorded side by side. The price: 9 ROMs of the older Mooneye
   whose names end in `-C` fail, because they judge a later revision. SameBoy does what they ask only from the revision
   D on, and one of them contradicts Gambatte's `lycint152_ly0stat_2`.
3. **When each write counts, in dots after the end of the machine cycle of the CPU that writes.** SCX counts at once for
   the fine scroll and 1 dot later for the tiles; SCY 1; WX and LCDC 0, but 1 for the choice of the tiles and of the
   maps, and for the size of the objects; WY 4, and it is compared a dot after that; the colours of the palette memory
   0, and BGP, OBP0 and OBP1 1 dot *before*. For SCY, Mealybug's notes say so: 2 dots later than on the DMG. The other
   numbers started from SameBoy's (`cgb_conflict_map`), and Mealybug's and
   Gambatte's pictures settled them.
4. **STAT and LYC.** A write to STAT does not request an interrupt by mistake, as Pan Docs says. It counts 2 dots later,
   and one to LYC 5 dots later. The bit of mode 2 is the exception: turned off it counts at once, and turned on it still
   finds the pulse of the mode 2 that started in those 2 dots. No document has this: it is what makes 60 more of
   Gambatte's ROMs pass.
5. **A CPU in HALT looks at the interrupts at the end of the machine cycle**, and not in its middle as on the DMG. This
   is what SameBoy does, and 12 more of Gambatte's `halt` ROMs pass.
6. **The palette memory is locked from the start of mode 3 to 4 dots after its end.** Pan Docs only says "during mode
   3". All of Gambatte's `cgbpal_m3` pass.
7. **Turning LCDC's bit of the objects off does not save their time** on the Color, and they are only hidden.
8. **In Non-CGB mode the picture has the Color's moments, and the DMG's rules and greys.** Its colours are of plan 27.
   Its video RAM starts with the logo, because Mealybug's pictures show the ® that the boot ROM leaves. This changes
   decision 10 of plan 25 for this mode.
9. **OPRI keeps what is written, and that has no effect**, because Pan Docs says that a write after boot changes
   nothing, though with a note that somebody has to verify it: in CGB mode the first object in
   OAM is in front, and in Non-CGB mode the one more to the left.

10. **The sources do not agree on BGPI, BGPD, OBPI and OBPD in Non-CGB mode.** Pan Docs and SameBoy say different things
    about writes, and no test ROM that we found judges them. What is written there is lost, and plan 27 comes back to it
    ([known gaps](../docs/architecture.md#known-gaps)).

## What was done

- The parts of the Color's picture are in `lib/ruby/gbc/cgb/`, each a class that inherits from the DMG's and has only
  what differs ([architecture](../docs/architecture.md#rendering)). `cgb-acid2` and `cgb-acid-hell` are identical.
- **What judges the picture, and what is left.** The [table](../docs/test-roms.md#how-many-pass) counts it, and the
  [known gaps](../docs/architecture.md#known-gaps) say why. Mealybug: 24 of 27 pictures of the revision C, and 10 of 20
  of the D. Gambatte: 113 of 118 pictures for the Color; in its folders about LY, STAT and mode 3, 622 of 633 ROMs pass
  and were 554, and in `window` 166 of 184 and were 140.
- **What the review found.** A write near the end of mode 3 could make the PPU lose the interrupt of that mode 0, on the
  DMG too, since plan 14. And a write to LYC let the CPU see an interrupt one machine cycle early. Both are fixed.
- The two ways of drawing were compared with 18 000 random pictures in each of the three models, and the suite has 1500
  for the two modes of the Color.
- `rake test_roms:compare` runs the console that the header of the ROM asks for, or that of `MODEL`, and compares
  colours in CGB mode.
- `--colour-correction` has the curves of SameBoy's mode `MODERN_BALANCED`. It was off if nobody said,
  and since M8 it is on, on the Color (decision 1).
- **Speed.** The DMG has the same digests and about the same speed: `fairylake` may be some 1% slower (-1.3% in 14
  rounds), and the other games did not change. Pokémon
  Crystal plays its opening in colour at 500 frames a second.

## References

[Palettes](https://gbdev.io/pandocs/Palettes.html), [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html),
[OAM](https://gbdev.io/pandocs/OAM.html), [cgb-acid2](https://github.com/mattcurrie/cgb-acid2),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='cgb-acid2/cgb-acid2.gbc'`. Expected: "identical", and a coloured face in
   `tmp/pictures/cgb-acid2-ours.png`.
2. Run `bundle exec exe/ruby-gbc roms/pokemon-crystal.gbc`. Expected: the opening in colour, with Unown on black and
   then a forest.
3. Run it again with `--no-colour-correction`. Expected: the same, with other tones. It shows best outdoors in the first
   town: the ground turns greenish, and the water a stronger blue. The boxes of text hardly change.

## Jargon

- **Attribute**: extra information about a tile: colours, mirroring, bank, priority.
- **Colour correction**: changing the colours so that a monitor shows them as the screen of the Color would.
- **Revision**: one of the versions of a chip. They differ in tiny ways, and each test was made with one of them.
