# 00 — Test ROM harness

**Status:** pending
**Depends on:** —
**Loop:** plan loop

## Goal

Fetch the community's test programs, CPU cases and reference logs reproducibly, without committing them, and let a spec
declare which of them it needs.

## In plain words

Other people wrote programs that check a Game Boy detail by detail. Before writing any emulator code we collect those
programs and check that each file is exactly the one we expect. They will judge everything that comes later.

## Context

- `ruby-nes` has a harness of the same kind (`spec/support/test_roms/`, its plan 02). Its method is reused; it is not
  copied blindly, because the files here come packed in archives.
- What exists, checked on 2026-12-23:

| Source | Pinned version | Format | Licence |
|---|---|---|---|
| [game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms) | release v7.0, SHA-256 `b9a9d7a1075aa35a3d07c07c34974048672d8520dca9e07a50178f5860c3832c` | one ZIP of 3.8 MB; entries stored or deflated | each suite's own; Blargg's declares none |
| [SingleStepTests/sm83](https://github.com/SingleStepTests/sm83) | commit `f9c30210245dd691661db39f5ace022c465ecc2f` | 500 JSON files, 1000 cases each, 167 MB in all | MIT |
| [Gameboy Doctor](https://github.com/robert/gameboy-doctor) | commit `cc742777af7d71de3061c65733ecfa250237012b` | 11 ZIP files, one log each, 0.3 to 39 MB | MIT |

- Files with no declared licence are only downloaded, never redistributed.

## Scope

In: a manifest with pinned versions and checksums; a downloader; ZIP extraction with `rubyzip`; `rake test_roms:fetch`; the
RSpec tags `test_rom:` and `local_rom:`; a CI job with a cache.
Out: running a ROM (plan 06), reading PNG files (plan 11), any emulator code.

## Design notes

- `TestRoms` lives in `spec/support/`: test tooling, not shipped.
- ZIP files are read with the gem `rubyzip`, a development dependency added by this plan (architecture decision 19).
  `TestRoms::ZipArchive` is a thin wrapper over it, so that the rest of the harness does not depend on the gem.
- An entry whose path would leave the destination folder is refused.
- A checksum that does not match stops the run and leaves no file behind.
- Specs of the harness use tiny archives built in the spec, never the network.
- Fetching is split in groups (`roms`, `cpu_cases`, `cpu_logs`), so that CI's fast job downloads only what it needs.

## Tasks

- [ ] `TestRoms::Manifest` over `spec/fixtures/test_roms.yml`
- [ ] `TestRoms::ZipArchive`
- [ ] `TestRoms::Downloader` and `TestRoms::Fetcher`: skip what is intact, replace what is damaged
- [ ] `rake test_roms:fetch` with an optional group
- [ ] the `test_rom:` and `local_rom:` tags: a missing file makes the example pending with the command to run
- [ ] CI job for the slow suite, under YJIT, with the downloads cached by the manifest's checksum
- [ ] `docs/test-roms.md`: each suite, its licence, how it reports a result, and the results table

## Acceptance criteria

- [ ] A fresh clone gets every file with one command, and a second run downloads nothing.
- [ ] Changing one byte of a fetched file makes the next run replace it.
- [ ] `git status` shows nothing after a fetch.
- [ ] `bundle exec rake` passes with and without the files fetched, and CI passes.

## Open decisions

1. How to fetch the sm83 cases: 500 raw files at the pinned commit, or one archive of the commit. Recommendation: one
   archive, with one checksum computed over the extracted contents, since GitHub does not promise that the archive's own
   bytes stay the same.
2. How many cases per opcode the fast suite runs. Recommendation: 20, and all 1000 in the slow suite.
3. Whether to fork the sources into the user's GitHub account as a fallback, as ruby-nes does. Recommendation: fork
   sm83 and Gameboy Doctor, which are fetched by commit. A fork of game-boy-test-roms would not help, because forks do
   not copy release files and we fetch its release; its Blargg ROMs have no licence that lets us publish a copy.

## References

[game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms),
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83),
[Gameboy Doctor](https://github.com/robert/gameboy-doctor), [Blargg's originals](https://github.com/retrio/gb-test-roms)

## Manual test

1. Run `bundle exec rake test_roms:fetch`. Expected: a line per file or group, no error.
2. Run it again. Expected: it says everything is intact and finishes at once.
3. Run `git status`. Expected: nothing new.

## Jargon

- **Pinned version**: an exact release or commit, so that the files never change under us.
- **Checksum**: a fingerprint of a file; a different byte gives a different one.
