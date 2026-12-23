# Kickoff: ruby-gbc

You are starting `ruby-gbc`, a Game Boy and Game Boy Color emulator in pure Ruby. You are running inside its folder,
which holds nothing but this file. This session prepares the project: skeleton, documentation and plans. **It writes no
emulator code.** Later sessions execute the plans one at a time.

Talk to me in Brazilian Portuguese. Everything persisted (plans, docs, code, comments, spec descriptions, commit
messages) is in English.

## 1. Purpose

A study project, not a product. In order of importance:

1. Learn the Game Boy hardware.
2. Find out how fast an accurate Game Boy Color emulator in pure Ruby can get.
3. Keep the code as readable as possible for humans who do not know the hardware by heart.

Goals 2 and 3 pull against each other. The rule: readable code is the default, and less readable code enters only with
a measured gain, confined to a hot path, and with its intent documented.

**Speed targets**

- Under YJIT: 60 fps in a window with crackle-free audio, for DMG games and for CGB games in double-speed mode.
- After that: the highest multiple of real time under YJIT, with the exact model.
- ZJIT and the interpreter are measured and reported in every benchmark, with no target.

**Reference games** (my own dumps, in the gitignored `roms/`)

- Pokémon Red
- The King of Fighters '95 and '96, the Game Boy versions

All three are games for the original Game Boy (DMG), so they exercise none of the Color-only features. The project
therefore also needs a reference game that is Color-only. My suggestion to decide on is Pokémon Crystal; confirm it
with me (section 8). Read each cartridge's mapper, RAM and CGB flag from its header; do not assume them.

## 2. Sources

Hardware facts come from these documents, never from memory and never from ruby-nes. Plans cite the page behind every
hardware fact a spec will assert. When sources disagree, record the disagreement in the plan and let a test ROM decide.

| Source | Use |
|---|---|
| [Pan Docs](https://gbdev.io/pandocs/) | Main reference, the counterpart of the NESdev Wiki |
| [Opcode tables](https://gbdev.io/gb-opcodes/optables/) and [Opcodes.json](https://gbdev.io/gb-opcodes/Opcodes.json) | Opcodes, cycles and flags as data |
| [RGBDS gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7) | Each instruction in prose |
| [Game Boy: Complete Technical Reference](https://gekkio.fi/files/gb-docs/gbctr.pdf) ([source](https://github.com/Gekkio/gb-ctr)) | CPU and MBCs cycle by cycle; incomplete |
| [The Cycle-Accurate Game Boy Docs](https://github.com/AntonioND/giibiiadvance/tree/master/docs) | Fine timing: timers, interrupts, DMA, CGB |
| [Old gbdev wiki](https://gbdev.gg8.se/wiki/) | Obscure details, mostly sound |
| [awesome-gbdev](https://github.com/gbdev/awesome-gbdev) | Index of everything else |
| [SameBoy](https://github.com/LIJI32/SameBoy) | Accurate reference emulator; also has open-source boot ROMs |

**Tests, the project's automatic judges**

| Suite | Judges |
|---|---|
| [SingleStepTests/sm83](https://github.com/SingleStepTests/sm83) | Each opcode, from JSON cases |
| Blargg's ROMs (in the collection below) | Instructions, timing, DMG and CGB sound |
| [Gameboy Doctor](https://github.com/robert/gameboy-doctor) | CPU trace against a reference log, the role nestest.log had |
| [dmg-acid2](https://github.com/mattcurrie/dmg-acid2), [cgb-acid2](https://github.com/mattcurrie/cgb-acid2) | PPU, by comparing an image |
| [Mooneye](https://github.com/Gekkio/mooneye-test-suite) | Timing and MBCs |
| [Mealybug Tearoom](https://github.com/mattcurrie/mealybug-tearoom-tests), [SameSuite](https://github.com/LIJI32/SameSuite) | Hard cases: mid-scanline changes, sound, CGB |
| [game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms) | Collection with most of the above compiled |

Check each suite's licence before relying on it. Test ROMs are fetched by a rake task, pinned to a version, into a
gitignored directory.

## 3. ruby-nes, the older sibling

`ruby-nes` is a finished NES emulator built the same way. Read it at `../ruby-nes`; if it is not there, use
https://github.com/bvicenzo/ruby-nes. Treat it as read-only.

Consult it whenever you are unsure how to structure, name, test, document or measure something. Start with:

- `CLAUDE.md`: working rules
- `docs/architecture.md`: components, clock model, § Hot paths, § Readability, and the numbered decisions log
- `docs/benchmarks.md` § Findings: every performance experiment, including the discarded ones
- `docs/GLOSSARY.md`, `docs/backend-comparison.md`, `docs/spinel.md`, `docs/test-roms.md`
- `plans/README.md` and the plans: format, size, order, and what had to be redone
- `bench/`, `rakelib/`, `.rubocop.yml`, `.github/workflows/ci.yml`: tooling to adapt

It is an authority on **method and on Ruby performance**, never on Game Boy hardware. Copy and adapt what is useful;
do not depend on it at runtime and do not extract a shared gem.

## 4. Premises

- Ruby 4.0.10 through mise, single-threaded. Gem `ruby-gbc`, namespace `Ruby::Gbc`, licence GPL-3.0-or-later.
- Pure Ruby core. Native libraries only in the frontend, which the core never requires.
- "GBC" names the project only. In code and docs the hardware models are `Dmg` and `Cgb`, as in Pan Docs, both
  expanded in the glossary.
- The original Game Boy comes first, complete and playable, then Color. The architecture must leave room for both
  from the first plan, without a model check per cycle on hot paths.
- The exact model is the default. An accuracy shortcut may exist only as an optional fast mode that I approve.
- TDD for every unit with behaviour: prose, `specify-behavior` skill, `write-tests` skill, red, green, branch coverage,
  RuboCop. Ruby style follows the `ruby-code-style` skill and `rubocop-vicenzo`.
- A large spec tree is a signal about the code. Split the code if a real redistribution exists; otherwise keep the tree
  as it is, without asking me. Never flatten it cosmetically.
- Readability rules are those of ruby-nes: no meaningless names, no abbreviations except documented hardware names,
  named constants citing their source, and inline bit operations on hot paths tagged `# glossary: <term>`.
- Desktop integrations cover the common Linux desktops (GNOME, KDE), not only my Omarchy/Hyprland.
- Every plan ends with numbered manual test steps with expected results, and explains the jargon it used.
- ROMs and Nintendo's boot ROMs are copyrighted and never committed.
- Local commits are free on a plan's own branch. Merging into `master` and pushing anything need my approval
  (section 6; section 8 has the rules of this session).
- No AI co-authorship: no `Co-Authored-By: Claude` trailer and no "Generated with Claude Code" line.

## 5. Inherited findings

Create `docs/inherited-findings.md` from this section. Its purpose: **what ruby-nes already proved is not tested again
from scratch.** For each finding, open its source in ruby-nes, confirm the number, and record: the claim, the
evidence, where it came from (plan, decision, benchmark section), the conditions (Ruby version, machine, workload),
its status here, and what would reopen it. If the source contradicts this file, the source wins; tell me.

A finding is reopened only by a new Ruby version, a profile of ruby-gbc that contradicts it, or a hardware difference
that removes its premise. Percentages are evidence from the NES workload, not predictions for this one.

Reference numbers, Super Mario Bros. 3 with audio, headless, i7-1185G7, Ruby 4.0.10 (plan 48): 88.7 fps under YJIT,
70.8 under ZJIT (76.6 after plan 51), 26.9 without a JIT.

### Adopt from the start

| Finding | Evidence | Source |
|---|---|---|
| Flag tests on hot paths are inline operators; `anybits?`/`nobits?` elsewhere | The predicates are C calls: converting them took a frame from 70.9 to 54.5 ms under YJIT (-23%) | plan 25, decision 72 |
| Opcode dispatch is a two-level `case`, on the high then the low nibble | Against one 256-way `case`: +21% YJIT, +261% ZJIT, -6% without a JIT. A table of lambdas was 16% slower than it under YJIT | plan 10 |
| Memory is an `Array` of Integer | Under YJIT a binary `String` was 3.6% slower and `IO::Buffer` 24% | plan 10, decision 2 |
| The status register is one boolean instance variable per flag, composed into a byte only when needed | About +5% under YJIT | plan 10, decision 6 |
| Banked memory is read through a table of window offsets | About 3%, kept for the flexibility | plan 19, decisions 46 and 52 |
| Components push their interrupts to the CPU; the CPU does not query them per instruction | A similar query per step cost about 8% under YJIT | decision 25 |
| The other components catch up with the CPU only at register accesses and at the next predictable event | About -7% per frame for the PPU; with runs of quiet cycles, -18% for the APU | plans 28 and 29, decisions 74, 78, 79 |
| Pixels are produced a tile at a time in unrolled code, with a per-dot path for partial tiles | -15% per frame, then -27% with precomputed tables. Calls per pixel cost more than their arithmetic | plans 28 and 30, decisions 76, 83, 84 |
| Muted channels, and channels at very short periods, must not cut the APU's runs | One game went from peaks of about 30 ms a frame to 18 | plan 33, decisions 94-96 |
| No shift by a varying amount on hot paths; multiply by a power of two from a table | YJIT turns it into a method call | plan 30, § Hot paths |
| A long catch-up loop calls a method per step instead of holding the body | The inline body ran about half as fast under YJIT | plan 29, decision 82 |
| No value on a hot path changes class after boot | +8.4% frames under ZJIT, +1.1% under YJIT | plan 51, decision 148 |
| Colour conversion happens on the GPU, uploading with `put_array_of_uint16` | Presenting a frame fell from about 3.2 to 0.8 ms | plan 32, decision 92 |
| raylib is the window backend, paced by the audio | Installs with the bundle on every system; tied with SDL3 on speed | plan 17 |
| On Linux, ask PulseAudio/PipeWire for 15 ms of latency before opening the device | 53 to 60 fps in the window | plan 39 |
| No Ractors | The components are coupled at cycle granularity | `plans/README.md`, § Backlog |

### Measure once here, then settle

- **Default JIT.** YJIT led on every ruby-nes workload, but by less with each round (ZJIT reached 85% of it).
- **Readable `Bits` helpers on per-instruction paths.** They cost nothing measurable under YJIT (+3.1%, within the
  noise) and 14% without a JIT. Since the interpreter has no speed target here, readable helpers may be affordable on
  more paths. "Readable is slow" was true of flag predicates and per-pixel calls, not of every helper.
- **The interrupt poll's cost per instruction.** Inlining it gave 14-16% on a CPU-only workload, but skipping it at
  rest gave only about 1% on whole frames.
- **ZJIT's profiling depth.** `--zjit-num-profiles=50` gave +13.2%.

### Tried and discarded: do not retry without a new reason

- A whole tile as a `while` loop with a `case`: about 48 ms a frame against 40 for the per-dot path it replaced.
- `Array#pack` to upload the frame: 2.24 ms against 0.35 for `put_array_of_uint16`.
- Skipping the poll at rest (about 1%), and replacing `super` on pattern reads (about 2% under ZJIT only).
- Isolated YJIT microbenchmarks: misleading by up to 4x.

### Not transferable

Whatever rests on the NES PPU's fixed timing, its attribute tables, its sprite evaluation or MMC3's A12 counter. The
Game Boy's mode 3 varies in length, and double speed gives the CPU more work per frame, so expect a different profile.
Profile before assuming where the time goes.

### Later experiment

Spinel, matz's ahead-of-time compiler, ran the unchanged ruby-nes core headless, up to 2.75x YJIT with type seeds
(plan 26, `docs/spinel.md`). Keep the core free of metaprogramming so the experiment can be repeated.

## 6. Working loops

Describe these in `CLAUDE.md`, so every plan states which one it uses.

1. **Plan loop, with me.** One plan at a time: refine it, get my approval, implement on the plan's branch, independent
   review, my review, merge. Architecture decisions and trades of readability for speed are always mine.
2. **Correctness loop, autonomous inside an approved plan.** Take the next failing test, find the documented behaviour,
   implement it test-first, run the suite, repeat. Never edit an expected result, skip a test or special-case a test
   ROM to get green. Stop and report after three failed attempts at the same test, or when sources conflict.
3. **Performance loop, autonomous inside an approved plan.** Profile, choose one hypothesis, prototype it, compare A/B,
   then keep or discard.
   - A/B runs are interleaved, against a worktree of the base commit, in the same session, over several rounds.
   - Keep a step only if the frame and audio digests are unchanged and YJIT gains at least 3%.
   - Record every result in `docs/benchmarks.md`, the discarded ones too, and in `docs/inherited-findings.md` when it
     confirms or overturns an inherited finding.
   - Rebuild a kept prototype test-first.
   - Stop when the plan's target is met or after three discarded hypotheses in a row.

**Commits and branches.** My review guards `master`, not each commit, so the autonomous loops can run without me:

- Once I approve a plan, create its branch from `master`, `plan-NN-short-name`. The plan's status and recorded decisions
  are its first commit.
- Correctness: one commit per unit, only with its specs and RuboCop green.
- Performance: one commit per optimisation kept, with the measured gain in the message. Prototypes live in throwaway
  worktrees; a discarded hypothesis leaves only its record in `docs/benchmarks.md`.
- An architecture decision the plan does not settle, or a trade of readability for speed, stops the loop: commit what
  is green, then ask me.
- When the plan is verified and independently reviewed, present the branch commit by commit and wait. Fixes become new
  commits.
- Only after my approval: merge into `master` by fast-forward, so the small commits stay as they are, push `master`,
  and delete the branch. Never push a plan's branch, force-push or rewrite `master` unless I ask.

Digests prove that an optimisation changed nothing, not that the output is right. Test ROMs prove correctness, and a
fidelity fix may change the digests on purpose, in a commit of its own that says so.

Slow suites and long emulator runs always use `RUBYOPT=--yjit`; coverage is a separate run. Before measuring ZJIT,
check that `ruby --zjit -e 'p RubyVM::ZJIT.enabled?'` prints `true`.

## 7. Deliverables of this session

1. **Skeleton.** Run `bundle gem .` in this folder, with RSpec, RuboCop and GitHub CI, and no MIT licence, code of
   conduct or changelog. It takes the name from the folder and gives `Ruby::Gbc`. Then adapt the licence, gemspec,
   Gemfile, `mise.toml`, `.rubocop.yml`, `.gitignore` and CI from ruby-nes. `bundle exec rake` must pass.
2. **`CLAUDE.md`**, adapted from ruby-nes: premises, sources, loops, commands.
3. **`docs/architecture.md`**: initial components, buses, clock model, hot-path and readability rules, and a decisions
   log starting at 1. Mark what is still a hypothesis.
4. **`docs/GLOSSARY.md`** and **`docs/inherited-findings.md`**.
5. **`plans/README.md`** (milestones, index with dependencies and status, backlog) and **one file per plan**.
6. **A `## Plan workflow profile` section in `CLAUDE.md`.** The global skill `/implement-plan`
   (`~/.claude/skills/implement-plan/`) executes the plans in every project and reads the project's sources, commands,
   review checklist and files never to commit from that section. Use the one in ruby-nes's `CLAUDE.md` as the model,
   and add a **Commits and branches** entry with the rules of section 6. The skill commits only at the end of a plan;
   say in the entry that it replaces that part of the skill's phases 3, 4, 6 and 7 (the profile wins over the skill).
   Do not create a project copy of the skill and do not edit it.

**Plans.** Use the ruby-nes format: goal, context, scope (in and out), design notes, tasks, acceptance criteria, open
decisions, references. Each must be self-contained enough for a clean session, and small enough to review at once.
Detail the plans up to the first playable DMG game; later ones may be shorter, to be refined when they start.

Order them so the judges exist before what they judge, and design for the inherited findings from the start instead of
rebuilding the renderer several times as ruby-nes did. A starting point to improve on:

test harness → cartridge and header → bus → SM83 CPU → interrupts and timers → CPU benchmark → PPU registers and
timing → background and window → sprites → joypad → headless and raylib frontends → frame benchmark → MBC1, MBC3 and
MBC5 → battery saves → APU → audio output → DMG performance pass → CGB palettes, VRAM and WRAM banks → double speed and
HDMA → CGB performance pass → save states, gamepad, ROM browser, menus → Spinel.

Each reference game should be a milestone. Candidates for the backlog: Super Game Boy features, link cable, rewind.

## 8. How to proceed

1. Read ruby-nes (section 3) and skim the sources enough to plan with them.
2. Present to me, in Portuguese: your understanding, the architecture in outline, the list of plans with one line each,
   anything here you disagree with, and the open decisions with a recommendation for each. At least:
   - the Color reference game;
   - clock model: catch-up at register accesses, as in ruby-nes, or something the Game Boy's timing requires;
   - boot: start from the documented post-boot state, or run SameBoy's open boot ROMs, which also matters for the
     colours a DMG game gets on a CGB;
   - which hardware revisions to model;
   - what the frame buffer holds, so DMG shades and CGB 15-bit colours share one contract.
3. **Stop and wait for my approval.**
4. Create the deliverables of section 7, committing locally as you go. My approval in step 3 covers these commits, and
   nothing is pushed yet.
   - The first commit is the untouched output of `bundle gem .`, before any edit, even if RuboCop or the specs fail on
     it. Its message gives the exact command and the Bundler version. Leave `KICKOFF.md` out of it.
   - The second commit adds `KICKOFF.md`.
   - Then small commits, one purpose each (licence, gemspec, Ruby version, RuboCop, CI, each document, the plans), so
     the history shows what came from the skeleton and what was added or fixed, and why.
   - Follow Conventional Commits, as in ruby-nes. Check `git status` before each commit: no `roms/`, no ROM.
5. Check them: `bundle exec rake` passes, links between documents work, every plan's dependencies exist, and no
   hardware fact lacks a source.
6. Present a summary of what was created, what you could not verify, and the first plan to run. **Stop and wait for my
   review.** Fixes I ask for become new commits; do not rewrite the earlier ones.
7. Once I approve, publish the project. Check that the branch is `master`, as in ruby-nes.
   - Create `bvicenzo/ruby-gbc` on GitHub with `gh repo create`, public like ruby-nes, and push. Confirm the name and
     the visibility with me right before creating it. If `gh` is missing or not signed in, tell me what to run.
   - Check that CI passes on the first push.
8. End there. Do not start plan 00 or any emulator code in this session.
