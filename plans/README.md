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
| M9: like a console | 42 | a whole session with only the gamepad |
| M10: ahead of time | 38 | the Spinel experiment, documented |

## Index

| # | Plan | Depends on | Status |
|---|---|---|---|
| 00 | [Test ROM harness](00-test-rom-harness.md) | — | done |
| 01 | [Cartridge and header](01-cartridge-and-header.md) | 00 | done |
| 02 | [Bus and clock](02-bus-and-clock.md) | 01 | done |
| 03 | [CPU: registers and loads](03-cpu-registers-and-loads.md) | 02 | done |
| 04 | [CPU: arithmetic and bits](04-cpu-arithmetic-and-bits.md) | 03 | done |
| 05 | [CPU: control flow](05-cpu-control-flow.md) | 04 | done |
| 06 | [Interrupts, HALT and serial](06-interrupts-halt-and-serial.md) | 05 | done |
| 07 | [Timer and divider](07-timer-and-divider.md) | 06 | done |
| 08 | [MBC1](08-mbc1.md) | 07 | done |
| 09 | [CPU benchmark](09-cpu-benchmark.md) | 08 | done |
| 10 | [PPU registers and timing](10-ppu-registers-and-timing.md) | 07 | done |
| 11 | [Background](11-background.md) | 10 | done |
| 12 | [Window](12-window.md) | 11 | done |
| 13 | [Sprites and OAM DMA](13-sprites-and-oam-dma.md) | 12 | done |
| 14 | [Mode 3 timing](14-mode-3-timing.md) | 13 | done |
| 15 | [Joypad](15-joypad.md) | 10 | done |
| 16 | [Headless frontend](16-headless-frontend.md) | 13, 15 | done |
| 17 | [MBC3 and MBC5](17-mbc3-and-mbc5.md) | 08, 16 | done |
| 18 | [Window and command line](18-raylib-window-and-cli.md) | 16, 17 | done |
| 19 | [Frame benchmark](19-frame-benchmark.md) | 18 | done |
| 20 | [Battery saves](20-battery-saves.md) | 18 | done |
| 21 | [APU: pulse channels](21-apu-pulses.md) | 13 | done |
| 22 | [APU: wave, noise and mixer](22-apu-wave-noise-mixer.md) | 19, 21 | done |
| 23 | [Audio output](23-audio-output.md) | 18, 22 | done |
| 24 | [DMG performance pass](24-dmg-performance-pass.md) | 14, 19, 20, 23 | done |
| 25 | [CGB model and banks](25-cgb-model-and-banks.md) | 24 | done |
| 26 | [CGB palettes and attributes](26-cgb-palettes-and-attributes.md) | 25 | done |
| 27 | [DMG games on the Color](27-dmg-games-on-cgb.md) | 26 | done |
| 28 | [Double speed](28-double-speed.md) | 25 | done |
| 29 | [VRAM DMA](29-vram-dma.md) | 26, 28 | done |
| 30 | [MBC3 clock](30-mbc3-clock.md) | 20 | done |
| 31 | [CGB sound](31-cgb-sound.md) | 22, 28 | done |
| 32 | [CGB performance pass](32-cgb-performance-pass.md) | 27, 29, 30, 31 | done |
| 33 | [Optional boot ROMs](33-optional-boot-roms.md) | 27 | done |
| 34 | [Save states](34-save-states.md) | 24 | done |
| 35 | [Gamepad](35-gamepad.md) | 18 | done |
| 36 | [ROM browser](36-rom-browser.md) | 20, 35 | done |
| 37 | [Pause menu](37-pause-menu.md) | 34, 36 | done |
| 38 | [Spinel](38-spinel.md) | 32 | pending |
| 39 | [Ruby 4.1](39-ruby-4-1.md) | 32 | done |
| 40 | [ZJIT as the default](40-zjit-as-the-default.md) | 39 | pending |
| 41 | [Settings](41-settings.md) | 37 | done |
| 42 | [Full screen](42-full-screen.md) | 41 | done |
| 43 | [Look of the menus](43-look-of-the-menus.md) | 42 | in progress |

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
- **Readable code on hot paths**, measured again on whole games: on Ruby 4.1 the `Bits` helpers cost the CPU alone 0.4%
  with YJIT and 2% with ZJIT, in noisy rounds ([plan 39](39-ruby-4-1.md#a-first-measure-on-2026-12-25)), and `anybits?`
  and shifts by a varying amount were not measured on it yet ([inherited findings](../docs/inherited-findings.md)).
- **Ractors**: not planned. The components are coupled at cycle granularity (architecture decision 20).
