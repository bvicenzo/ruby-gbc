# 25 — CGB model and banks

**Status:** pending
**Depends on:** [24](24-dmg-performance-pass.md)
**Loop:** plan loop, correctness loop

## Goal

The `Cgb` model beside `Dmg`: its post-boot state, its memory banks and its registers, with the picture still in greys.

## In plain words

The Color is the same console with more memory and new controls. First we add the memory and the controls; the colours
come next.

## Context

- [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html): VBK, WBK, SPD, SYS, OPRI, `$FF72-$FF75`. The post-boot
  state: [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html). The revision is CPU CGB E.
- Registers that do not exist in Non-CGB mode read as documented there.

## Scope

In: `Model` for both consoles, 2 VRAM and 8 WRAM banks, the registers, `--model cgb`.
Out: colours (plan 26), DMG games on the Color (plan 27), speed (plan 28), infrared (reads as no signal).

## Design notes

- `Dmg` must not slow down: this plan measures it before and after.
- Banks only change entries of the window tables of plan 02.
- The CGB's timer may differ from the DMG's when TAC is written, and the sources disagree about how (plan 07, decision
  2). Gambatte's `tima` ROMs marked `cgb04c` can judge it.

## Tasks

- [ ] The model as a composition, chosen by the header or by option
- [ ] VRAM and WRAM banks
- [ ] `$FEA0-$FEFF` as revision E answers it ([Memory Map](https://gbdev.io/pandocs/Memory_Map.html))
- [ ] Registers and post-boot state
- [ ] The CGB's rule for writes to TAC

## Acceptance criteria

- [ ] Mooneye's `misc/boot_regs-cgb`, `misc/boot_hwio-C`, `misc/boot_div-cgbABCDE` and `misc/bits/unused_hwio-C` pass,
  or each has a recorded reason that names the plan that closes it.
- [ ] The DMG digests are unchanged and its speed is within the noise.

## Open decisions

None yet; refine when the plan starts.

## References

[CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html),
[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite)

## Manual test

1. Run `bundle exec rake test_roms:report`. Expected: the CGB table with these ROMs passing.

## Jargon

- **CGB Mode**: the Color with its extras on.
