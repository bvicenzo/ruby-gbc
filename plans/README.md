# ruby-gbc plans

The road from an empty gem to a Game Boy and a Game Boy Color in Ruby, at real speed and with sound. Plans run in order;
each says what it depends on. New to emulators? Start with [`how-a-game-boy-works.md`](../docs/how-a-game-boy-works.md).

## Conventions

- Plans are written in English and discussed with the user in Portuguese.
- Each names its **working loop** (`CLAUDE.md`, § Working loops): plan, correctness or performance.
- Each has the same sections: goal, in plain words, context, scope, design notes, tasks, acceptance criteria, open
  decisions, references, manual test, jargon. When it is done it gains a "What was done" section.
- Hardware behaviour asserted in a spec is backed by the plan's references, never by memory.
- Test ROM paths are those of the pinned collection of plan 00.
- **Open decisions** are settled with the user when the plan starts, and written into the plan.
- A plan is **done** only when every acceptance criterion is checked. Its status here and in its file change together.
- Plans 00 to 18 are detailed. The later ones are shorter on purpose and are refined when they start.

## Milestones

| Milestone | Reached after | What it proves |
|---|---|---|
| M1: the CPU is right | 08 | the sm83 cases, Blargg's `cpu_instrs` and Gameboy Doctor's logs pass |
| M2: the first numbers | 09 | the interpreter, YJIT and ZJIT measured on the CPU alone |
| M3: the picture is right | 13 | dmg-acid2 matches, pixel by pixel |
| M4: the first game | 18 | a DMG reference game is playable in a window, without sound |
| M5: Pokémon Red | 20 | it plays and keeps its saves |
| M6: The King of Fighters '95 and '96 | 24 | both, and Pokémon Red, at real speed with sound |
| M7: colour | 26 | cgb-acid2 matches, pixel by pixel |
| M8: Pokémon Crystal | 32 | the Color game at real speed with sound |
| M9: like a console | 37 | a whole session with only the gamepad |
| M10: ahead of time | 38 | the Spinel experiment, documented |

## Index

| # | Plan | Depends on | Status |
|---|---|---|---|
| 00 | [Test ROM harness](00-test-rom-harness.md) | — | in progress |
| 01 | [Cartridge and header](01-cartridge-and-header.md) | 00 | pending |
| 02 | [Bus and clock](02-bus-and-clock.md) | 01 | pending |
| 03 | [CPU: registers and loads](03-cpu-registers-and-loads.md) | 02 | pending |
| 04 | [CPU: arithmetic and bits](04-cpu-arithmetic-and-bits.md) | 03 | pending |
| 05 | [CPU: control flow](05-cpu-control-flow.md) | 04 | pending |
| 06 | [Interrupts, HALT and serial](06-interrupts-halt-and-serial.md) | 05 | pending |
| 07 | [Timer and divider](07-timer-and-divider.md) | 06 | pending |
| 08 | [MBC1](08-mbc1.md) | 07 | pending |
| 09 | [CPU benchmark](09-cpu-benchmark.md) | 08 | pending |
| 10 | [PPU registers and timing](10-ppu-registers-and-timing.md) | 07 | pending |
| 11 | [Background](11-background.md) | 10 | pending |
| 12 | [Window](12-window.md) | 11 | pending |
| 13 | [Sprites and OAM DMA](13-sprites-and-oam-dma.md) | 12 | pending |
| 14 | [Mode 3 timing](14-mode-3-timing.md) | 13 | pending |
| 15 | [Joypad](15-joypad.md) | 10 | pending |
| 16 | [Headless frontend](16-headless-frontend.md) | 13, 15 | pending |
| 17 | [MBC3 and MBC5](17-mbc3-and-mbc5.md) | 08, 16 | pending |
| 18 | [Window and command line](18-raylib-window-and-cli.md) | 16, 17 | pending |
| 19 | [Frame benchmark](19-frame-benchmark.md) | 18 | pending |
| 20 | [Battery saves](20-battery-saves.md) | 18 | pending |
| 21 | [APU: pulse channels](21-apu-pulses.md) | 13 | pending |
| 22 | [APU: wave, noise and mixer](22-apu-wave-noise-mixer.md) | 19, 21 | pending |
| 23 | [Audio output](23-audio-output.md) | 18, 22 | pending |
| 24 | [DMG performance pass](24-dmg-performance-pass.md) | 14, 19, 20, 23 | pending |
| 25 | [CGB model and banks](25-cgb-model-and-banks.md) | 24 | pending |
| 26 | [CGB palettes and attributes](26-cgb-palettes-and-attributes.md) | 25 | pending |
| 27 | [DMG games on the Color](27-dmg-games-on-cgb.md) | 26 | pending |
| 28 | [Double speed](28-double-speed.md) | 25 | pending |
| 29 | [VRAM DMA](29-vram-dma.md) | 26, 28 | pending |
| 30 | [MBC3 clock](30-mbc3-clock.md) | 20 | pending |
| 31 | [CGB sound](31-cgb-sound.md) | 22, 28 | pending |
| 32 | [CGB performance pass](32-cgb-performance-pass.md) | 27, 29, 30, 31 | pending |
| 33 | [Optional boot ROMs](33-optional-boot-roms.md) | 27 | pending |
| 34 | [Save states](34-save-states.md) | 24 | pending |
| 35 | [Gamepad](35-gamepad.md) | 18 | pending |
| 36 | [ROM browser](36-rom-browser.md) | 20, 35 | pending |
| 37 | [Menus and settings](37-menus-and-settings.md) | 34, 36 | pending |
| 38 | [Spinel](38-spinel.md) | 32 | pending |

## Backlog

Ideas without a plan. One becomes a plan when the user asks for it.

- **Super Game Boy** features: borders, palettes and multiplayer
  ([Pan Docs](https://gbdev.io/pandocs/SGB_Functions.html)).
- **Link cable** between two emulators ([Pan Docs](https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html)).
- **Rewind**, on top of save states (plan 34).
- **The DMG's OAM corruption bug**, judged by Blargg's `oam_bug`
  ([Pan Docs](https://gbdev.io/pandocs/OAM_Corruption_Bug.html)).
- **More mappers**: MBC2, MBC30, and the rarer ones ([Pan Docs](https://gbdev.io/pandocs/MBCs.html)).
- **Infrared** ([Pan Docs](https://gbdev.io/pandocs/IR.html)).
- **Other revisions** of each model, if a test or a game asks for one.
- **Ractors**: not planned. The components are coupled at cycle granularity (architecture decision 20).
