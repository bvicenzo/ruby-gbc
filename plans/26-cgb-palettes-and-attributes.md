# 26 — CGB palettes and attributes

**Status:** pending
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
- Colour correction is the frontend's business and off in tests.

## Tasks

- [ ] Palette registers and lock
- [ ] Attributes in both drawing paths
- [ ] Priorities, a row of the table per example
- [ ] Mealybug's CGB pictures: match, or a gap that names the revision

## Acceptance criteria

- [ ] cgb-acid2 matches. **Milestone M7.**
- [ ] Mealybug's CGB results are recorded, with revisions C and D side by side.
- [ ] The DMG digests are unchanged.

## Open decisions

1. Colour correction on or off by default in the window. Recommendation: decide with the user, looking at both.

## References

[Palettes](https://gbdev.io/pandocs/Palettes.html), [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html),
[OAM](https://gbdev.io/pandocs/OAM.html), [cgb-acid2](https://github.com/mattcurrie/cgb-acid2),
[Mealybug Tearoom Tests](https://github.com/mattcurrie/mealybug-tearoom-tests)

## Manual test

1. Run `bundle exec rake test_roms:compare ROM='cgb-acid2/cgb-acid2.gbc'`. Expected: "identical", and a coloured face.

## Jargon

- **Attribute**: extra information about a tile: colours, mirroring, bank, priority.
