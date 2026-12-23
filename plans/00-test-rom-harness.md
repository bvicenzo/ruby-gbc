# 00 — Test ROM harness

**Status:** done (2026-12-23)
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
| [game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms) | release v7.0, SHA-256 `b9a9d7a1075aa35a3d07c07c34974048672d8520dca9e07a50178f5860c3832c` | one ZIP of 3.8 MB: 5100 files, 177 MB unpacked | each suite's own; Blargg's declares none |
| [SingleStepTests/sm83](https://github.com/SingleStepTests/sm83) | commit `f9c30210245dd691661db39f5ace022c465ecc2f` | 500 JSON files, 1000 cases each: 167 MB, or 32 MB as the ZIP of the commit | MIT |
| [Gameboy Doctor](https://github.com/robert/gameboy-doctor) | commit `cc742777af7d71de3061c65733ecfa250237012b` | 11 ZIP files, one log each: 133 MB, or 1.86 GB unpacked | MIT |

- Files with no declared licence are only downloaded, never redistributed.

## Scope

In: a manifest with pinned versions and checksums; a downloader; ZIP extraction with `rubyzip`; `rake test_roms:fetch`;
the RSpec tags `test_rom:` and `local_rom:`; a CI job with a cache; public forks of sm83 and Gameboy Doctor.
Out: running a ROM (plan 06), running the sm83 cases (plan 03), reading a log out of its ZIP (plan 06), reading PNG
files (plan 11), any emulator code.

## Design notes

- `TestRoms` lives in `spec/support/`: test tooling, not shipped.
- ZIP files are read with the gem `rubyzip`, a development dependency added by this plan (architecture decision 19).
  `TestRoms::ZipArchive` is a thin wrapper over it, so that the rest of the harness does not depend on the gem.
- An entry whose path would leave the destination folder is refused.
- Fetching is split in groups (`roms`, `cpu_cases`, `cpu_logs`), so that CI's fast job downloads only what it needs.
- There are two kinds of package. An `ArchivePackage` is one ZIP to unpack (the ROMs, the sm83 cases). A `FilePackage`
  is a set of files kept as they come (the logs).
- The files land in `spec/fixtures/test_roms/`: the ROM collection at its root, so that a path is the one the
  collection uses (`blargg/cpu_instrs/cpu_instrs.gb`); the cases in `sm83/`; the logs in `gameboy-doctor/`.
- One RSpec hook, `RequiredFiles`, serves both tags; each tag brings its own rule for what is missing.
- Specs of the harness use tiny archives built in the spec and an HTTP server on this machine, never the network.

## Decisions

Settled with the user on 2026-12-23.

1. **Integrity is checked on the contents, not on the ZIP.** GitHub does not promise that the ZIP of a commit keeps the
   same bytes. For each archive we make a list of "SHA-256, path" lines, sorted by path, in the format of `sha256sum`;
   the manifest pins only the checksum of that list. The list is written beside the files, in `.checksums/`, outside
   git, so a spec can check the one ROM it uses without reading the other 5099.
2. **Nothing is written before it is checked.** An archive is unpacked in memory and compared with the manifest; then
   only the missing or damaged files are written, each to a temporary name and renamed into place.
3. **The logs stay zipped.** Unpacked they take 1.86 GB. Each is a file of a pinned commit, so its own bytes are pinned;
   plan 06 reads the log as a stream.
4. **The fast suite runs 20 sm83 cases per opcode**, the slow one all 1000. Plan 03 implements it.
5. **Public forks of sm83 and Gameboy Doctor** in the user's account are the second source of each (both are MIT). The
   ROM collection has no fallback: a fork does not copy release files, and Blargg's ROMs have no licence that lets us
   publish a copy.
6. **A path no package lists is an error once every list is present**, which is always so in CI. Before the fetch it
   cannot be told from a missing file, so the example is pending.
7. **CI is checked on a pull request**, in this plan and in every later one (`CLAUDE.md`). After the user
   approves the review, the branch is pushed and a pull request opened; when CI is green the agent merges it by
   fast-forward and deletes the branch.

## Tasks

- [x] `TestRoms::Checksums`: the list of a package's files; what is missing or damaged in a folder
- [x] `TestRoms::ZipArchive`
- [x] `TestRoms::ArchivePackage`, `TestRoms::FilePackage` and `TestRoms::Manifest`, over `spec/fixtures/test_roms.yml`
- [x] `TestRoms::Downloader` (which follows redirects: the release needs it), `TestRoms::Sources` and
  `TestRoms::Fetcher`: skip what is intact, replace what is damaged
- [x] `rake test_roms:fetch` with an optional group
- [x] `RequiredFiles`, the `test_rom:` and `local_rom:` tags: a missing file makes the example pending with the command
  to run
- [x] The forks of sm83 and Gameboy Doctor
- [x] CI job for the slow suite, under YJIT, with the downloads cached by the manifest's checksum
- [x] `docs/test-roms.md`: each suite, its licence, how it reports a result, and the results table

## Acceptance criteria

- [x] A fresh clone gets every file with one command, and a second run downloads nothing.
- [x] Changing one byte of a fetched ROM, sm83 case or log makes the next run replace it.
- [x] With the first source out of reach, sm83 and the logs come from the forks.
- [x] A checksum that does not match stops the run and leaves no file behind.
- [x] An example whose file is missing is pending and shows the command.
- [x] `git status` shows nothing after a fetch.
- [x] `bundle exec rake` passes with and without the files fetched, with full branch coverage of the harness.
- [x] Both CI jobs pass, and a second run takes the files from the cache.

## What was done

- `rake test_roms:fetch` brings the three packages: 5100 files of the ROM collection, 500 files of sm83 cases and 11
  zipped logs. The harness is in `spec/support/test_roms/`, with 100% of its branches covered.
- `test_rom:` and `local_rom:` share one RSpec hook, `RequiredFiles`. RSpec runs a `before(:context)` of the
  configuration only for the outermost group with the tag, so the hook adds a check of its own to every group inside.
- The independent review also found that a download cut short looked like a wrong checksum, and that a strange file name
  inside a ZIP kept the fork from being tried. Both are fixed.
- CI has two jobs. The slow one has no example until plan 03. A second run took every file from the cache.
- Every plan now ends with a pull request, which follows `.github/pull_request_template.md`.

## References

[game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms),
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83),
[Gameboy Doctor](https://github.com/robert/gameboy-doctor), [Blargg's originals](https://github.com/retrio/gb-test-roms)

## Manual test

1. Run `bundle exec rake test_roms:fetch`. Expected: a line per package, no error.
2. Run it again. Expected: it says everything is up to date and finishes in a few seconds.
3. Run `git status`. Expected: nothing new.

## Jargon

- **Pinned version**: an exact release or commit, so that the files never change under us.
- **Checksum**: a fingerprint of a file; a different byte gives a different one.
- **Fork**: a copy of someone's repository in one's own GitHub account.
- **Pending**: an RSpec example that is reported but not run, with the reason.
