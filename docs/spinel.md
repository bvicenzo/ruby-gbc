# Spinel: the emulator compiled ahead of time

[Spinel](https://github.com/matz/spinel) is the compiler of matz, the author of Ruby. It reads a whole Ruby program,
finds out which kind of value each variable holds, writes the program again in C, and lets the C compiler make an
executable of it. That happens once, before the program runs: *ahead of time*. YJIT and ZJIT, the compilers inside Ruby,
do their work while the game is already running.

[Plan 38](../plans/38-spinel.md) asked two questions. Does the core of this emulator compile? And how fast is it then?

## The answer

- **The core compiles**, with two lines written in another way, in a copy that only Spinel sees.
- **It plays the same.** In the six workloads the pictures and the sound are those of Ruby, to the last bit, and the 11
  test ROMs of Blargg for the CPU pass in the same number of machine cycles.
- **It is about as fast as YJIT, and slower than ZJIT.** Out of the box, whole games run at 54% to 75% of the speed of
  YJIT. With a file that tells it the types that it did not find, they get to 91% to 103%. Against ZJIT, which is faster
  than YJIT in the games, the best is 78% to 90%. That is 6 to 7 times as fast as Ruby with no JIT.

So Spinel is no reason to change how the emulator runs. It stays as an experiment that can be repeated.

In [ruby-nes](https://github.com/bvicenzo/ruby-nes), the older sibling of this emulator, the answer is another: there
Spinel is faster than both JITs. [Beside ruby-nes](#beside-ruby-nes) says where the two part.

## The numbers

The medians of 3 rounds, in frames a second, on 2026-12-29, with Ruby 4.1.0, Spinel 2026.12.22.1 and gcc 16.2.1. The
real console makes 59.73. The [whole tables](benchmarks.md#spinel-with-more-type-seeds-cpu) have the spread and the
digests. Two equal runs differ by up to 10% on this computer.

| Workload | No JIT | YJIT | ZJIT | Spinel | with types | and wrapping integers | Best of Spinel against YJIT | against ZJIT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| fairylake | 260 | 1597 | 2007 | 870 | 1460 | 1570 | 98% | 78% |
| pokemon-red | 217 | 1257 | 1446 | 722 | 1294 | 1208 | 103% | 89% |
| king-of-fighters-95 | 87 | 617 | 685 | 341 | 595 | 585 | 96% | 87% |
| king-of-fighters-96 | 90 | 602 | 690 | 342 | 621 | 607 | 103% | 90% |
| pokemon-crystal | 83 | 511 | 568 | 383 | 488 | 498 | 98% | 88% |
| cpu-instructions | 81 | 555 | 541 | 309 | 502 | 507 | 91% | 94% |
| The CPU alone, in million machine cycles a second | 2.93 | 21.26 | 18.16 | 11.59 | 16.62 | 16.59 | 78% | 92% |

- **Spinel** is the program with only the [two workarounds](#in-the-emulator-two-lines-changed-only-for-spinel).
- **With types** adds the [type seeds](#the-type-seeds). They are worth 27% to 82% in the games.
- **And wrapping integers** adds the option `--int-overflow=wrap`: a number too large for 64 bits starts again from the
  smallest, where Ruby would make it larger. The emulator never has such numbers. It changed the games by -7% to +8%,
  which is what two equal runs differ.

### Beside ruby-nes

ruby-nes was measured again on 2026-12-28
([its report](https://github.com/bvicenzo/ruby-nes/blob/ff23d0b/docs/spinel.md)), on this same computer, with the same
Ruby, the same release of Spinel and the same gcc. So none of those explains a difference between the two any more, as
they might with its first numbers, from a Mac, Ruby 4.0.9 and an older Spinel.

Frames a second still cannot be compared, because a frame of the NES is other work than one of the Game Boy. What can be
is how many times faster each way of running is than the same emulator with no JIT:

| | Games here | Super Mario Bros. 3 in ruby-nes | The CPU alone, here | The CPU alone, ruby-nes |
|---|---:|---:|---:|---:|
| YJIT | 5.8 to 7.1 | 5.6 | 7.3 | 7.1 |
| ZJIT | 6.7 to 7.9 | 8.2 | 6.2 | 8.4 |
| Spinel | 3.3 to 4.6 | 4.0 | 4.0 | 5.6 |
| Spinel, with types and wrapping integers | 5.6 to 6.7 | 12.0 | 5.7 | 10.3 |

- **In the games, the JITs and Spinel by itself do about the same for both emulators.** By itself, Spinel loses to both
  JITs in both.
- **What differs is what the types are worth.** They make the game 3 times as fast in ruby-nes, and 1.3 to 1.8 times
  here. With them ruby-nes runs at 1.5 times the speed of ZJIT, and this emulator at 78% to 90% of it.

So the cause is in the two programs, or in their types, and not in Spinel's release or the computer. Part of it is
known: [our bus still handles values with no type](#where-the-types-are-lost).

Two cautions: ruby-nes measured one game and this emulator five, and its speed with no JIT comes from a single round.

## How to repeat it

```sh
bundle exec rake spinel:fetch                          # once; about 7 minutes
bundle exec rake bench:spinel WORKLOADS=fairylake      # the CPU, and one game
bundle exec rake bench:spinel ROUNDS=3                 # everything; about 25 minutes, and more to compile
```

- `spinel:fetch` downloads the release 2026.12.22.1, compares its SHA-256 with the one that GitHub publishes, and builds
  it in `tmp/spinel/`, which takes 466 MB. It installs nothing in the system. It needs `make` and a C compiler.
- `bench:spinel` compiles `spinel/cpu.rb` and `spinel/frames.rb` once for each configuration, about a minute each, and
  keeps the executables until some source changes. Then it measures them in turns with Ruby, and stops if the pictures,
  the sound or the machine cycles differ. `CONFIGURATIONS` needs one of Ruby, such as `yjit`, or there is nothing to
  compare with.
- Right after a compilation the processor is hot, and the first round is slower. For numbers to keep, run it again.
- The programs in `spinel/` are plain Ruby, which Ruby itself runs too. That is how the specs check them.

One trap, already solved: Spinel asks git for its own commit while it builds. Inside this repository it would find the
commit of the emulator, so the task tells git where to stop looking, with `GIT_CEILING_DIRECTORIES`.

## What stood in the way

### In the emulator: two lines, changed only for Spinel

| Line | What Spinel does | What it compiles instead |
|---|---|---|
| `Apu#status`: `each_with_index.sum(power) { ... }` | refuses it: `unsupported ... CallNode sum` | `power + each_with_index.sum { ... }` |
| `Cpu::Registers`: `ZEROS = members.to_h { ... }` | compiles it, and the program stops with `undefined local variable or method 'members'` | `Registers.members.to_h { ... }` |

Both are defects of Spinel, which changes every week, so `lib/` does not have these changes. They are *workarounds*, in
`spinel/workarounds/`, and each has two files: a small program that shows the defect, and the patch.

Before `bench:spinel` compiles, it copies the code to `tmp/spinel/source/`. Then it compiles each small program and
compares what it prints with what Ruby prints. **The patch is applied to the copy only if Spinel still gets the small
program wrong.** If it does not, the task says that the workaround can be deleted. So a new release of Spinel needs
nobody to remember this list. A spec says so when a patch no longer fits the code of `lib/`.

For two days `lib/` had both changes, and they did not make the emulator slower: with YJIT, in 5 rounds against the
commit from before them, the six workloads changed by -1.9% to +1.3%, less than what two equal runs differ. They left
because the code should not follow the defects of a compiler that does not run it.

### In the benchmarks: loading less

- **`net/http`, the ZIP files and the PNG pictures** come along with the harness of the test ROMs, and Spinel refuses
  them. The programs in `spinel/` name one by one the files that they need.
- **`tmpdir`** compiled, but took the compilation from about one minute to more than four.
- **`SimpleDelegator`** hands over any message to another object, whatever its name. Spinel could then no longer tell
  what any method received, in the whole program. `TimedFrontend` now names the five messages that it hands over.
- **`RubyVM`** does not exist in an executable. `Configuration.start_jit` leaves at once when `RUBY_ENGINE` is `spinel`,
  and Spinel leaves out what comes after.

## The type seeds

Where Spinel does not find out which kind of value a variable holds, the program has to ask each time that it is used.
The value travels in a box with a label. The option `--warn-widen` lists those places. The main causes:

- **`Console#restore`** replaces the parts of the console with what `Marshal.load` gives, which may be anything.
- **The model is a value.** `Console` gets `Dmg` or `Cgb` and asks it for the parts, so each part may be of either.
- **The devices of the bus** are of many classes, in one list.

[`spinel/sig/gbc.rbs`](../spinel/sig/gbc.rbs) says what 324 instance variables hold, and what the few methods that build
the mapper of a cartridge are given. Ruby never reads it.

Most of it was not written by hand. A script that is not kept played the six workloads and noted the class of every
instance variable of every object. Those that Spinel already knew were taken out, which changed nothing in the speed.
The rest came from asking [where the types are lost](#where-the-types-are-lost). The seeds were then compared with the
objects of consoles in Ruby, with one cartridge for each mapper that they name.

**Spinel trusts the seeds**, so a wrong one could change what the game does. The configuration
`spinel with checked types` makes the program check them while it runs, and stop where it finds a wrong one:

```sh
bundle exec rake bench:spinel CONFIGURATIONS='yjit,spinel with checked types'
```

All six workloads and Blargg's ROMs pass with it. Nobody played a game with the mapper MBC5 compiled. It has to run
again whenever the seeds change. But [that check has
limits](https://github.com/matz/spinel/blob/2026.12.22.1/docs/rbs-extract.md#checking-seeds): it only tells a number
from an object, not one class from another, it accepts any `nil`, and it only sees the code that runs. The stronger
proof is that the pictures and the sound are the same.

### Where the types are lost

To say what more variables hold was not enough. What helped was the question that ruby-nes asked: where is the first
value with no type born? One such value makes the next one unknown too. `--warn-widen` follows them back, and the C that
Spinel writes shows the result: a method that gives an integer starts with `sp_oint`, and one that gives a box with
`sp_RbVal`. In the hottest path, the byte that the CPU reads from the cartridge, there were three places:

1. **The cartridge.** `Console` is given a `cartridge` and asks for its `rom`. The workload of the benchmark has a `rom`
   too, so Spinel took it for either of them, and the bytes of the ROM were of an unknown type. A seed for `@rom` was
   given up without a word. Seeds that say that the parameter is a `Cartridge` solved it.
2. **The mappers that no game uses.** MBC5 and `RomAndRam` had no seeds, because no workload has them. But they may take
   the place of the mapper that a game does use, so the doubt about them reached every game.
3. **The devices of the bus.** `Bus#read` asks `read` of whichever device is at the address, and for Spinel that may be
   `Bus` itself. So what `Bus#read` gives depends on what `Bus#read` gives, and stays unknown. **No seed solves this.**

The seeds for the first two are in the file. For the third, a throwaway copy had `.to_i` after what the bus gets from
its parts, which tells Spinel that it is a number. Both compared with the seeds from before, in 5 rounds in turns ([the
table](benchmarks.md#where-spinel-loses-the-types)):

| | The new seeds | The new seeds, and `.to_i` in the bus |
|---|---:|---:|
| fairylake | +2.4% | +2.7% |
| king-of-fighters-95 | +14.3% | +25.0% |
| pokemon-red | +8.5% | +17.7% |

The change to the bus was not kept: it is for the user to decide whether the benchmark should measure other code than
that of the emulator.

### What was tried before

Seeds for the parameters and the results of the methods too, of all or of some of them, and for the lists of true and
false. In 5 rounds, none gained 3% in the three games tried, so none was kept
([the table](benchmarks.md#the-type-seeds-of-spinel-plan-38)). One more idea, the types of the lists of lists where the
mixers keep ready tiles, was refused by Spinel.

"No gain" may only mean that Spinel did not use them. It gives up a seed without a word when a value that it cannot type
may reach it, and the option `--strict-rbs`, which turns each doubt into an error, names many of those.

It still gives up 10 of the 324 variables, which stay in a box with the seed or without it: the video memory and the
object memory as the drawing reads them, the wave of the pulses, four lists of colours and pixels, and the boot ROM.
That is where to look next.

## Defects of Spinel

Drafts for [its issues](https://github.com/matz/spinel/issues). Nobody filed them: that is up to the user. All were seen
in 2026.12.22.1.

**1. `sum` with a start, over `each_with_index`, is refused.**

```ruby
puts [true, false, true].each_with_index.sum(128) { |on, number| on ? 1 << number : 0 }
```

Ruby prints `133`. Spinel says `unsupported puts argument: node 4 (CallNode sum)`. With no start it compiles.

**2. `members`, called in the body of a class made by `Data.define` and opened again, does not exist.**

```ruby
Point = Data.define(:x, :y)

class Point
  NAMES = members
end

p Point::NAMES
```

Ruby prints `[:x, :y]`. The executable stops with `undefined local variable or method 'members' for class Point`. With
`Point.members` it works.

**3. A seed can make a method change a copy, and nothing says so.** With seeds for the methods of `Dmg::BootLogo`, the
call `tiles(rom).tap { |bytes| put_in_map(bytes) }` gave back the tiles without the map, and the logo was missing from
the first picture. The configuration that checks the seeds did not notice; the digests did. In other places Spinel
refuses such a program (`the argument would be copied`). We could not repeat it in a small program.

**4. A seed can make C that does not compile.** When the seed of a parameter names a class, and the argument is of a
class that inherits from it, the C compiler stops with `incompatible pointer types`. Not tried in a small program.

## What was not tried

- **The window.** It is where ruby-nes stopped, so the plan left it out.
- **A part of the emulator compiled as an extension of Ruby**, with the window still in Ruby.
- **Other options of the C compiler.** In one run of three games, gcc and clang
  were equally fast with the options that Spinel gives them.
