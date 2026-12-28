# ruby-gbc

A Game Boy and Game Boy Color emulator in pure Ruby 4.1.0. It is a study project, not a product. In order: learn the
hardware, find out how fast an accurate emulator in Ruby can get, and keep the code readable for people who do not know
the hardware by heart. Readable code is the default; less readable code enters only with a measured gain, confined to a
hot path, with its intent documented.

The hardware models are `Dmg` (original) and `Cgb` (Color), in one emulator. `Dmg` comes first, complete and playable.
"GBC" names the project only.

## Language

- **Conversation in Portuguese (pt-BR).** Present, discuss and review plans with the user in Portuguese.
- **Persisted artifacts in English:** plans, documents, code, comments, commit messages, spec descriptions.
- **Write documents for a layperson.** The user is learning emulation from them: explain each idea in plain words before
  the details, and add new terms to `docs/GLOSSARY.md`.

## Sources of truth

**The Game Boy's documentation is the truth about the hardware.** Never memory, and never ruby-nes. Cite the page behind
every hardware fact a spec asserts. When sources disagree, record it in the plan and let a test ROM decide.

| Source | Use |
|---|---|
| [Pan Docs](https://gbdev.io/pandocs/) | main reference |
| [Opcode tables](https://gbdev.io/gb-opcodes/optables/), [Opcodes.json](https://gbdev.io/gb-opcodes/Opcodes.json) | opcodes, cycles and flags as data |
| [RGBDS gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7) | each instruction in prose |
| [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) | CPU and mappers cycle by cycle; incomplete |
| [TCAGBD](https://github.com/AntonioND/giibiiadvance/tree/master/docs) | fine timing: timers, interrupts, DMA, CGB |
| [Old gbdev wiki](https://gbdev.gg8.se/wiki/) | obscure details, mostly sound |
| [SameBoy](https://github.com/LIJI32/SameBoy) | accurate reference emulator, and open boot ROMs |
| [awesome-gbdev](https://github.com/gbdev/awesome-gbdev) | index of everything else |

**ruby-nes** (`../ruby-nes`, or https://github.com/bvicenzo/ruby-nes) is the older sibling, read-only. Consult it on
method, structure and Ruby performance. What agrees with the Game Boy's documentation is reused; what does not is
dropped and built from the documentation. Its performance findings are in `docs/inherited-findings.md`; do not test them
again from scratch.

**Judges.** The test suites of `plans/00-test-rom-harness.md` say whether the emulation is right. Digests only say that
an optimisation changed nothing. Never edit an expected result, skip a test or special-case a test ROM to get green.

## Premises

- Single-threaded, with a pure Ruby core. Native libraries only in the frontend, which the core never requires.
- No model test per cycle on hot paths: models are composed when the console is built.
- The exact model is the default. An accuracy shortcut may exist only as an optional fast mode the user approves.
- Real time is 59.73 frames per second, the Game Boy's rate.
- YJIT is the target. ZJIT and the interpreter are measured in every benchmark, with no target.
- Desktop integrations cover the common Linux desktops (GNOME, KDE), not only Hyprland.
- Architecture decisions, and trades of readability for speed, are always the user's.

## Plans

The work follows `plans/`, with the index and status in `plans/README.md`. Each plan is self-contained, names its
working loop, and ends with a manual test and its jargon. If a plan turns out wrong or incomplete, edit it and say so,
instead of silently diverging.

## Working loops

1. **Plan loop, with the user.** One plan at a time: refine it, get approval, implement it on its branch, independent
   review, pull request, the user's review on it, merge.
2. **Correctness loop, autonomous inside an approved plan.** Take the next failing test, find the documented behaviour,
   implement it test-first, run the suite, repeat. Stop and report after three failed attempts at the same test, or when
   sources conflict.
3. **Performance loop, autonomous inside an approved plan.** Profile, choose one hypothesis, prototype it, compare A/B,
   then keep or discard.
   - A/B runs are interleaved, against a worktree of the base commit, in the same session, over several rounds.
   - Keep a step only if the frame and audio digests are unchanged and YJIT gains at least 3%.
   - Record every result in `docs/benchmarks.md`, the discarded ones too, and in `docs/inherited-findings.md` when it
     confirms or overturns a finding.
   - Rebuild a kept prototype test-first.
   - Stop when the plan's target is met, or after three discarded hypotheses in a row.

A fidelity fix may change the digests on purpose, in a commit of its own that says so.

## TDD workflow

For every unit with behaviour:

1. Describe the intended behaviour in prose, including what must NOT happen.
2. Run the `specify-behavior` skill for the spec tree and its open decisions.
3. Resolve the open decisions with the user, then run the `write-tests` skill to fill the tree.
4. Watch it fail, implement, get it green.
5. Branch coverage of the unit: `COVERAGE=1 bundle exec rspec <file>`.
6. `bundle exec rubocop` clean on every touched file.

A large spec tree is a signal about the code. Split the code if a real redistribution of decisions exists; otherwise
keep the tree as it is, without asking. Never flatten it cosmetically.

## Code style

Follow the `ruby-code-style` skill; RuboCop inherits `rubocop-vicenzo`. Never run `rubocop -A` to fix
`Layout/LineLength`.

**[`docs/architecture.md`](docs/architecture.md) is the single source of truth** for the architecture and the
conventions: components, clock model, layout, hot paths, readability, decisions log. Read it before writing code. In
short:

- No meaningless names, and no abbreviations except documented hardware names, expanded in `docs/GLOSSARY.md`.
- Magic numbers are named constants citing their source.
- Hot paths (per instruction, access, dot or sound step): integers, preallocated arrays, no allocation, no
  metaprogramming, inline bit operations tagged `# glossary: <term>`.
- Elsewhere: `Ruby::Gbc::Bits` helpers and `anybits?`, `allbits?`, `nobits?`.

## Plan workflow profile

Read by the global skill `/implement-plan [NN]`. Do not copy or edit the skill.

- **Sources of truth:** the documents of § Sources of truth that the plan cites, never memory and never ruby-nes.
- **Unit commands:** `bundle exec rspec <spec file>`; `COVERAGE=1 bundle exec rspec <spec file>` for branch coverage;
  `bundle exec rubocop <touched files>`.
- **Full verification:** `bundle exec rake`. When the plan touches the CPU, the bus, the timer, the PPU, the APU, the
  console or a mapper, `SLOW=1 RUBYOPT=--yjit bundle exec rake` instead, which includes the examples tagged
  `slow: true`. Coverage is a separate run, without `SLOW`.
- **Entry point cases:** runs against a test ROM (`test_rom:`) or a local dump (`local_rom:`) are a `context` of the
  entry point they call, never a `describe` of their own.
- **Review checklist:**
  - Every hardware fact asserted in a spec or a constant cites its page.
  - No expected result was edited, no test skipped, no test ROM special-cased.
  - Hot paths follow `docs/architecture.md` § Hot paths, with no model test on them.
  - Every rule of § Readability; acronyms and glossary tags are in `docs/GLOSSARY.md`.
  - The core requires nothing from the frontends.
  - The plan's manual test works as written, and its jargon is explained.
- **Never commit:** ROMs (`*.gb`, `*.gbc`, anything in `roms/` but its `.keep`), boot ROMs, saves (`*.sav`),
  fetched test ROMs, `coverage/`. Check `git status` before each commit.
- **Commits and branches:** this entry **replaces** what the skill's phases 3, 4, 6 and 7 say about when to commit,
  merge and push. The user's review guards `master`, not each commit.
  - Once the user approves a plan, create its branch from `master`, `plan-NN-short-name`. The plan's status and recorded
    decisions are its first commit.
  - Correctness: one commit per unit, only with its specs and RuboCop green.
  - Performance: one commit per optimisation kept, with the measured gain in the message. Prototypes live in throwaway
    worktrees; a discarded hypothesis leaves only its record in `docs/benchmarks.md`.
  - An architecture decision the plan does not settle, or a trade of readability for speed, stops the loop: commit what
    is green, then ask the user.
  - When the plan is verified and independently reviewed, push the branch and open a pull request that fills in
    `.github/pull_request_template.md`, in English. No approval is needed for this. Give the user the link and wait: the
    user reads the diff there and answers in the conversation. Fixes become new commits on the same branch.
  - Only after the user's approval in the conversation, and with CI green, commit the plan's `done` status. When CI is
    green again, merge into `master` by fast-forward (`git merge --ff-only`, never GitHub's button, which rewrites the
    commits or adds one), push `master`, and delete the branch, here and on GitHub.
  - Never force-push or rewrite `master` unless the user asks.
  - Conventional Commits, with **no AI co-authorship**: no `Co-Authored-By: Claude` trailer and no "Generated with
    Claude Code" line.

## Commands

- `bundle exec rake`: tests and lint
- `bundle exec exe/ruby-gbc roms/<file>`: plays a ROM in a window; `--help` lists the keys and the options
- `bundle exec exe/ruby-gbc run roms/<file> --frames 300 --screenshot tmp/picture.png`: plays with no window, and prints
  the digests of the pictures and of the sound; `--input` takes the buttons from a file, and `--wav` saves the sound
- `bundle exec rake test_roms:fetch`: fetch what is missing or damaged of the test ROMs, CPU cases and logs; one group
  alone with `'test_roms:fetch[roms]'`, `[cpu_cases]` or `[cpu_logs]`. A spec declares a file with `test_rom: 'path'`
- `bundle exec rake rom:header ROM='roms/<file>'`: what a ROM's header says; also for names with commas or brackets
- `bundle exec rake cpu:trace ROM='roms/<file>' COUNT=10`: the CPU's state before each of the first instructions, on
  the console that the header chooses, or on that of `MODEL=dmg` or `MODEL=cgb`
- `bundle exec rake test_roms:run ROM='<path>'`: runs a test ROM until it says whether it passed, on the DMG or, with
  `MODEL=cgb`, on the Color; the path starts from `spec/fixtures/test_roms/`
- `bundle exec rake test_roms:compare ROM='<path>'`: compares the screen of a test ROM with the picture of its suite,
  and leaves both in `tmp/pictures/`; same start of the path
- `RUBYOPT=--yjit bundle exec rake test_roms:report`: runs the ROMs about timing, interrupts and the picture, and writes
  how many pass in `docs/test-roms.md`
- `bundle exec rake 'cpu:doctor[6]'`: compares the CPU with a whole reference log, 1 to 11; use `RUBYOPT=--yjit`
- `bundle exec rake bench:cpu`: the speed of the CPU, drawing included, with no JIT, YJIT and ZJIT; `RECORD='<title>'`
  keeps the table in `docs/benchmarks.md`
- `bundle exec rake bench:variants VARIANTS=a,b CONFIGURATIONS=yjit ROUNDS=3`: compares ways of writing the same code
- `bundle exec rake bench:frames`: the speed of whole games, with no JIT, YJIT and ZJIT; `WORKLOADS=fairylake`,
  `CONFIGURATIONS=yjit` and `ROUNDS=3` choose, and `RECORD` keeps the table. `'zjit with 50 profiles'` is measured only
  when asked for
- `bundle exec rake 'bench:compare[<commit>]'`: the code as it is against a commit, in turns, in 5 rounds; says whether
  the digests are equal. It decides whether an optimisation is kept
- `bundle exec rake profile:frames`: where the time of each game goes
- `bundle exec rake spinel:fetch`: fetches Spinel and builds it in `tmp/spinel/`, which takes minutes, once
- `bundle exec rake bench:spinel`: the CPU and whole games compiled by Spinel, beside Ruby; takes the same variables as
  `bench:frames`, and `spinel with checked types` is measured only when asked for (`docs/spinel.md`)
- `bundle exec rspec`: tests; `SLOW=1` adds the slow ones, always with `RUBYOPT=--yjit`; `COVERAGE=1` is a separate run
- `WINDOW=1 bundle exec rspec --tag window`: the examples of the window, which is hidden; they need a display
- `bundle exec rubocop`: lint
- `ruby --zjit -e 'p RubyVM::ZJIT.enabled?'`: must print `true` before ZJIT is measured

The Ruby version comes from `mise.toml`. If the shell picks another one, prefix the commands with `mise exec --`.

## ROMs

ROMs and Nintendo's boot ROMs are copyrighted and never committed. `roms/` is in the repository, empty, and holds
the user's own dumps: Pokémon Red, The King of Fighters '95 and '96 (Game Boy versions), and Pokémon Crystal (Western
version). Read each cartridge's mapper, RAM and CGB flag from its header; do not assume them.
