# 26 — CGB palettes and attributes

**Status:** in progress (base ad72958)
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

- [ ] Palette registers and lock
- [ ] Attributes in both drawing paths
- [ ] Priorities, a row of the table per example
- [ ] Mealybug's CGB pictures: match, or a gap that names the revision
- [ ] The moments of LY, LYC, STAT and the window on the Color: the ROMs pass, or a gap

## Acceptance criteria

- [ ] cgb-acid2 matches. **Milestone M7.**
- [ ] Mealybug's CGB results are recorded, with revisions C and D side by side.
- [ ] The DMG digests are unchanged.

## Decisions

1. **The colours are shown as they are, and `--colour-correction` in the window imitates the screen of the Color.** The
   user can compare the two and change the default: it is one constant.
2. **The moments of the picture are those of the CPU CGB C, though the console is a CPU CGB E** (architecture, decision
   12). The judges of the picture are of that revision: Gambatte's names with `cgb04c`, and 27 pictures of Mealybug
   against 20 of the revision D. The two are recorded side by side.
3. **When each write counts, in dots after the end of the machine cycle of the CPU that writes.** SCX counts at once for
   the fine scroll and 1 dot later for the tiles; SCY 1; WX and LCDC 0, but 1 for the choice of the tiles and of the
   maps, and for the size of the objects; WY 4, and it is compared a dot after that; the colours of the palette memory
   0, and BGP, OBP0 and OBP1 1 dot *before*. The numbers started from SameBoy's (`cgb_conflict_map`), and Mealybug's and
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
9. **OPRI is only read**, because Pan Docs says that a write after boot changes nothing: in CGB mode the first object in
   OAM is in front, and in Non-CGB mode the one more to the left.

## References

[Palettes](https://gbdev.io/pandocs/Palettes.html), [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html),
[OAM](https://gbdev.io/pandocs/OAM.html), [cgb-acid2](https://github.com/mattcurrie/cgb-acid2),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='cgb-acid2/cgb-acid2.gbc'`. Expected: "identical", and a coloured face.

## Jargon

- **Attribute**: extra information about a tile: colours, mirroring, bank, priority.
