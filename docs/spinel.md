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
- **It is not faster than the JITs.** Out of the box, whole games run at 54% to 68% of the speed of YJIT. With a file
  that tells it the types that it did not find, they get to 81% to 96%, and with integers that wrap, to 97% at best.
  Against ZJIT, which is faster than YJIT in the games, the best is 72% to 80%. That is still 5 to 6.5 times as fast as
  Ruby with no JIT.

So Spinel is no reason to change how the emulator runs. It stays as an experiment that can be repeated.

In [ruby-nes](https://github.com/bvicenzo/ruby-nes), the older sibling of this emulator, the answer is another: there
Spinel is faster than both JITs. [Beside ruby-nes](#beside-ruby-nes) says where the two part.

## The numbers

The medians of 3 rounds, in frames a second, on 2026-12-27, with Ruby 4.1.0, Spinel 2026.12.22.1 and gcc 16.2.1. The
real console makes 59.73. The [whole tables](benchmarks.md#spinel-plan-38-cpu) have the spread and the digests.

| Workload | No JIT | YJIT | ZJIT | Spinel | with types | and wrapping integers | Best of Spinel against YJIT |
|---|---:|---:|---:|---:|---:|---:|---:|
| fairylake | 244 | 1628 | 2128 | 916 | 1494 | 1535 | 94% |
| pokemon-red | 214 | 1341 | 1581 | 758 | 1124 | 1147 | 86% |
| king-of-fighters-95 | 89 | 593 | 670 | 337 | 536 | 535 | 90% |
| king-of-fighters-96 | 89 | 635 | 675 | 342 | 521 | 519 | 82% |
| pokemon-crystal | 80 | 548 | 570 | 374 | 444 | 447 | 82% |
| cpu-instructions | 80 | 543 | 521 | 317 | 519 | 526 | 97% |
| The CPU alone, in million machine cycles a second | 2.88 | 20.00 | 17.23 | 11.03 | 15.41 | 16.36 | 82% |

- **Spinel** is the program as it is.
- **With types** adds the [type seeds](#the-type-seeds). They are worth 19% to 64% in the games.
- **And wrapping integers** adds the option `--int-overflow=wrap`: a number too large for 64 bits starts again from the
  smallest, where Ruby would make it larger. The emulator never has such numbers. It gained 6% in the CPU alone, and at
  most 3% in the games, which is about what two equal runs differ.

### Beside ruby-nes

ruby-nes was measured again on 2026-12-28
([its report](https://github.com/bvicenzo/ruby-nes/blob/ff23d0b/docs/spinel.md)), on this same computer, with the same
Ruby, the same release of Spinel and the same gcc. So none of those explains a difference between the two any more, as
they might with its first numbers, from a Mac, Ruby 4.0.9 and an older Spinel.

Frames a second still cannot be compared, because a frame of the NES is other work than one of the Game Boy. What can be
is how many times faster each way of running is than the same emulator with no JIT:

| | Games here | Super Mario Bros. 3 in ruby-nes | The CPU alone, here | The CPU alone, ruby-nes |
|---|---:|---:|---:|---:|
| YJIT | 6.3 to 7.1 | 5.6 | 6.9 | 7.1 |
| ZJIT | 7.1 to 8.7 | 8.2 | 6.0 | 8.4 |
| Spinel | 3.5 to 4.7 | 4.0 | 3.8 | 5.6 |
| Spinel, with types and wrapping integers | 5.4 to 6.3 | 12.0 | 5.7 | 10.3 |

- **In the games, the JITs and Spinel by itself do about the same for both emulators.** By itself, Spinel loses to both
  JITs in both.
- **What differs is what the types are worth.** They make the game 3 times as fast in ruby-nes, and 1.2 to 1.7 times
  here. With them ruby-nes runs at 1.5 times the speed of ZJIT, and this emulator at 72% to 80% of it.

So the cause is in the two programs, or in their types, and not in Spinel's release or the computer. Which part of them
it is, nobody has found out. [What Spinel does with the types](#the-types-that-spinel-does-not-use) is a lead.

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

[`spinel/sig/gbc.rbs`](../spinel/sig/gbc.rbs) says what 306 instance variables hold. Ruby never reads it.

The file was not written by hand. A script that is not kept played the six workloads and noted the class of every
instance variable of every object. Those that Spinel already knew were taken out, which changed nothing in the speed.
What no workload used, such as the mapper MBC5, has no seeds. It should be slower and just as right, but nobody played
such a game compiled.

**Spinel trusts the seeds**, so a wrong one could change what the game does. The configuration
`spinel with checked types` makes the program check them while it runs, and stop where it finds a wrong one:

```sh
bundle exec rake bench:spinel CONFIGURATIONS='yjit,spinel with checked types'
```

All six workloads and Blargg's ROMs pass with it. It has to run again whenever the seeds change. But
[that check has limits](https://github.com/matz/spinel/blob/2026.12.22.1/docs/rbs-extract.md#checking-seeds): it only
tells a number from an object, not one class from another, it accepts any `nil`, and it only sees the code that runs.
The stronger proof is that the pictures and the sound are the same.

### What was tried on them

Seeds for the parameters and the results of the methods too, of all or of some of them, and for the lists of true and
false. In 5 rounds, none gained 3% in the three games tried, so none was kept
([the table](benchmarks.md#the-type-seeds-of-spinel-plan-38)). Those of all the methods would also have doubled the
file. One more idea, the types of the lists of lists where the mixers keep ready tiles, was refused by Spinel.

### The types that Spinel does not use

ruby-nes found that Spinel gives up some seeds without a word, when a value that it cannot type may reach them. The
option `--strict-rbs` turns each doubt into an error. Here it names 21 of the lists of numbers in our file. The C that
Spinel writes tells which of them were really given up: 9 kept their type, and 12 stay in a box, with the seed or
without it. Those 12 are among the lists read most: the ROM of the cartridge, the video memory and the object memory as
the drawing reads them, the wave of the pulses, and some lists of colours and pixels.

It also names many of the seeds for methods that were tried and discarded. So "no gain" may mean that Spinel did not use
them, and not that they are worth nothing.

This does not explain the difference from ruby-nes by itself, because there too the lists of the cartridge stay in a
box. It says where to look first.

What is left, in the profile of the executable, is spread: boxed values in the lists of lists, reads of the cartridge
and of the bus, and the drawing of tiles. No single place stands out.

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
