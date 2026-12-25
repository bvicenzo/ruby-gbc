# Reference games

The four games this emulator must run, and what their cartridges hold. The dumps are the user's own, in `roms/`, and are
never committed: only what is on this page is. Terms are in the [glossary](GLOSSARY.md).

## Cartridges

Read on 2026-12-23 with `bundle exec rake rom:header ROM='roms/<file>'`. Every header checksum is right.

| Game | File in `roms/` | Title in the header | Color | Mapper | ROM | RAM |
|---|---|---|---|---|---:|---:|
| Pokémon Red | `pokemon-red.gb` | `POKEMON RED` | not supported | MBC3 + RAM + BATTERY | 1 MiB | 32 KiB |
| The King of Fighters '95 (USA) | `king-of-fighters-95.gb` | `NETTOU KOF 95` | not supported | MBC1 | 512 KiB | none |
| Nettou The King of Fighters '96 (Japan) | `king-of-fighters-96.gb` | `NETTOU KOF 96` | not supported | MBC1 | 512 KiB | none |
| Pokémon Crystal (USA, Europe, version 1.1) | `pokemon-crystal.gbc` | `PM_CRYSTAL` | required | MBC3 + CLOCK + RAM + BATTERY | 2 MiB | 32 KiB |

The SHA-256 identifies the exact dump, so that a result can be repeated:

| File | SHA-256 |
|---|---|
| `pokemon-red.gb` | `5ca7ba01642a3b27b0cc0b5349b52792795b62d3ed977e98a09390659af96b7b` |
| `king-of-fighters-95.gb` | `0eac0600e7d9b243c5c648fc3d9f8b5d9962e3634d6ff0d6f1873281d31e8ff7` |
| `king-of-fighters-96.gb` | `dbb3b21e278803c484826a1fae99dc4b167fab86b506cb0694132d716c0f83de` |
| `pokemon-crystal.gbc` | `fdcc3c8c43813cf8731fc037d2a6d191bac75439c34b24ba1c27526e6acdc8a2` |

## What they need

- **MBC1** for both King of Fighters ([plan 08](../plans/08-mbc1.md)).
- **MBC3** for both Pokémon ([plan 17](../plans/17-mbc3-and-mbc5.md)), with a battery to keep the saves
  ([plan 20](../plans/20-battery-saves.md)) and, for Crystal, a clock ([plan 30](../plans/30-mbc3-clock.md)).
- **The Color** for Crystal, which declares that it does not run on the original.

## Results

Played with no window on 2026-12-24, by `ruby-gbc run` on the DMG, and looked at by eye. The buttons came from a script.

| Game | What it shows |
|---|---|
| Pokémon Red | the opening, the title, and, after Start, the menu with NEW GAME |
| The King of Fighters '95 | the opening, and, after Start, the title with PRESS START |
| Nettou The King of Fighters '96 | the opening, and, after Start, the title with PUSH START |
| Pokémon Crystal | its own notice, "This Game Pak is designed only for use on the Game Boy Color", as on a real DMG |

They had no sound then, and nothing was saved when they ended.

On the Color, on 2026-12-25, Pokémon Crystal went from its opening to a walk in New Bark Town, in colour and with sound
([the speed of that walk](benchmarks.md#the-color-plan-32)).
