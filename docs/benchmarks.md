# Benchmarks

How fast the emulator is, and what each attempt to make it faster gave, the discarded ones too. A result is only worth
what its conditions say, so each table has them. For what ruby-nes had already found, see
[inherited findings](inherited-findings.md).

## How to read a table

- **Million machine cycles a second**: how much of the console's time was emulated in a second of ours. A machine cycle
  is the time of one access to memory. The console makes 1.048576 million of them a second
  ([Rendering](https://gbdev.io/pandocs/Rendering.html)).
- **Real time**: the same number as a share of the console's speed. At 100% the emulator is exactly as fast as it.
- **Spread**: how far from the median the farthest run is, as a share of the median. A change smaller than it says
  little.
- **Change** and **By round**: how much faster than the baseline a variant was, in the median and in each round. A
  variant is the same code written another way ([plan 09](../plans/09-cpu-benchmark.md)).
- **Configuration**: Ruby with no JIT (`interpreter`), or with one of its two JITs, the compilers that turn code into
  machine code while it runs. `at start` means that the JIT was on from the first instruction, and `with 50 profiles`
  that ZJIT got the option `--zjit-num-profiles=50`; see below. Those that start with `spinel` are no Ruby, but an
  executable that Spinel compiled before ([Spinel](spinel.md#the-numbers)).
- **Workload**: the piece of work that is always repeated. In the tables of frames, a ROM, the buttons that are pressed
  in it, and which frames are measured ([plan 19](../plans/19-frame-benchmark.md#design-notes)).
- **99% of the frames within**: the time that all the frames take at most, but for the slowest one in a hundred. The
  sound needs every frame ready in 16.7 ms, however fast the mean is.
- **Slowest frame** and **Gaps in the sound**, since plan 40: they count every frame of the run, those of the warm-up
  too, because the JIT compiles most in the first ones. The gaps are worked out, and not heard: a frame makes 16.75 ms
  of sound, at most two such chunks wait for the card, and a gap is a frame that takes longer than what waits
  ([the pace of the sound card](#the-pace-of-the-sound-card)). To draw in the window takes time too, and is not counted.
- **Pictures**, **Sound** and **Digest**: whether two versions drew and sounded the same, by the fingerprints of every
  picture and of every sample of the run.

The tables of the CPU measure the CPU, the bus, the cartridge, the timer and the serial port, with no sound. Since plan
10 the PPU is there too, and since plan 11 it draws the background, so numbers from before and after those plans do not
compare. A whole game is slower, and has tables of its own.

## Summary

Plan 40, on 2026-12-30, on Ruby 4.1.0: **ZJIT is the default**. It stopped the game to compile, and left holes in the
sound; now, in five minutes of each game in a window, it leaves none in three of them, and as many as YJIT in Pokémon
Crystal. It spends 3% to 23% fewer cycles of the processor in each frame than YJIT did, but a second game in the same
window, from a cartridge of another kind, runs slower than with YJIT
([what was tried](#zjit-without-holes-in-the-sound)).

On 2026-12-29, the same emulator compiled ahead of time by Spinel: **it is about as fast as with YJIT, and slower than
with ZJIT**. Whole games run at 91% to 103% of the speed of YJIT when it is told the types, and at 54% to 75% when it is
not. The CPU alone gets to 78% ([what was found](spinel.md)). In plan 38, two days before and with fewer types, the
games got to 81% to 97%.

Plan 39, on 2026-12-25, the same emulator on Ruby 4.1.0, which came out that day:

- **With YJIT the games run at 9 to 28 times the speed of the console**, 9.6 to 36 times with ZJIT, and 1.36 to 4.1
  times with no JIT ([the table](#whole-frames-plan-39)).
- **ZJIT is now faster than YJIT on average.** It runs about three times as fast as on Ruby 4.0.10. In the games it
  leads by 5% to 28%, and with 50 profiles by 13% to 28%. In `cpu-instructions`, which is no game, it loses by 5%, and
  wins by 2% with the 50 profiles.
- **YJIT stays the default**, because ZJIT stops the game for longer when it compiles, and does it again in the middle
  of the game, which leaves more holes in the sound ([what was measured](#ruby-41-plan-39)).
- **YJIT gained too**: 15% to 41% in the four commercial games.

Plan 32, on 2026-12-25, on Ruby 4.0.10, with the Color too:

- **With YJIT the games run at 7 to 27 times the speed of the console**, 3.4 to 11.6 times with ZJIT, and 1.35 to 4.2
  times with no JIT. Pokémon Crystal is at 7.9 times with YJIT, a little faster than both King of Fighters.
- **Double speed fits too.** A program that never rests, and draws little, runs at 8.7 times the speed of the console.
  The walk of Pokémon Crystal, forced to double speed by hand, was as fast as at normal speed: the game has no more to
  do, and only rests more.
- **One change was kept**, and made Pokémon Crystal 13% faster ([what was tried](#the-color-plan-32)).
- **The games of the original lost 1% to 2% since plan 24**
  ([the numbers](#frames-the-games-of-the-original-against-plan-24)).

Plan 24, on 2026-12-25, on Ruby 4.0.10, whole games with their sound and no window:

- **With YJIT the games run at 7.5 to 28 times the speed of the console**, 3.5 to 12 times with ZJIT, and at least 1.5
  times with no JIT. The slowest are both King of Fighters.
- **The six changes of the plan made them 31% to 85% faster**. The largest is to draw up to the next event at once
  ([what was tried](#the-drawing-of-whole-games)).
- **The picture is still the largest part**: 54% to 59% of the time in the three games of the user. The CPU, the bus and
  the cartridge are a quarter of it in The King of Fighters.
- **YJIT stays the default**, at about twice the speed of ZJIT as it comes ([the numbers](#zjit-with-more-profiles)).

Plan 09, on 2026-12-24, on Ruby 4.0.10, the CPU alone:

- **With YJIT it runs at about 30 times the speed of the console**, 9 times with ZJIT and 4 times with no JIT.
- **YJIT must start late.** Turned on together with Ruby, it gives less than a third of that speed.
- **Calling the devices only when one has something to do gave +14%**, and it is the one change that was kept.

### The JIT starts late

The first measures of this plan, with `ruby --yjit`, gave 8.6 million machine cycles a second, and variants that changed
almost nothing seemed to win 40%. Asking the process where it was, many times a second, showed why: half of the time it
was in the interpreter, although the JIT was on. `Bus#read_work_ram`, which reads every instruction of a program that
runs from RAM, never ran as machine code.

Ten lines without any emulator show the same under YJIT:

```ruby
MASK = 0xFFF
def inner(number) = number & MASK
def outer(number, use) = use ? inner(number) : number
def drive(use) = 1_000.times { |number| outer(number, use) }

5.times { inner(1) } if ARGV.first == 'first' # `inner` runs interpreted before anything is compiled
200.times { drive(false) }                    # `outer` is compiled, and has never called `inner`
7_000.times { drive(true) }
```

When `inner` had run before, a call took 7 ns; when its first call came from compiled code, 34 ns, and it never
recovered. With the literal `0xFFF` in the place of the constant, both take 7 ns.

So the program runs interpreted for a while and then calls `RubyVM::YJIT.enable`. How long is enough, for the CPU alone,
in millions of machine cycles a second, on the machine of the tables below:

| Interpreted frames before YJIT | Time they take | First session | Second session |
|---:|---:|---:|---:|
| 0 | 0 ms | 9.7 | 9.3 |
| 1 | 5 ms | 9.7 | 9.3 |
| 3 | 15 ms | 22.6 | 22.8 |
| 10 | 47 ms | 30.2 | 30.6 |
| 60 | 303 ms | 30.8 | 31.0 |

The numbers of the first paragraph were seen on the way, and have no table here. Neither have the options that did not
help: other values of `--yjit-call-threshold`, `--yjit-cold-threshold` and `--yjit-mem-size`.

**What is not known:** which rule inside YJIT does it. We saw the effect, and did not confirm the cause in its source.
ZJIT also gains by starting late, 5.1 to 9.2, but the ten lines above run the same in it both ways, so its reason is
another one, and we did not look for it. That is the CPU alone, which runs at full speed from the start. A game does
not, and since plan 40 ZJIT starts with its first frame ([why](#zjit-without-holes-in-the-sound)).

### The devices called by deadline

After each instruction the console asked the timer and the serial port to catch up with the clock. Now the interrupt
controller keeps the dot of the nearest thing that any of them has to do, and the console compares one number.

Ruby 4.0.10, 11th Gen Intel Core i7-1185G7, power profile performance, load 0.64 at the start. Each number is the median
of 3 runs, in millions of machine cycles a second, in turns with the commit before (`7d46d66`):

| Configuration | Before | After | Change by round |
|---|---|---|---|
| yjit | 27.4, 27.6, 28.1 | 31.6, 31.4, 31.7 | +15%, +14%, +13% |
| zjit | 7.5, 7.5, 7.5 | 9.1, 9.0, 9.2 | +21%, +20%, +22% |
| interpreter | 3.4, 3.6, 3.6 | 3.9, 3.4, 4.1 | +14%, -5%, +15% |

An earlier session, under YJIT only, gave +14%, +13%, +13%, +14% and +15% in five rounds. With no JIT the rounds do not
agree, so that gain is likely but not measured well.

### The PPU without pixels

Plan 10 connected the PPU, which has something to do at least once in each frame. The same machine, in turns with the
commit before (`d91e6b8`), 5 runs in each round, in millions of machine cycles a second:

| Configuration | Before | After | Change by round |
|---|---|---|---|
| yjit | 31.6, 30.2, 29.8 | 32.2, 29.6, 29.1 | +2%, -2%, -2% |
| zjit | 9.0, 8.3, 8.4 | 8.3, 8.2, 7.8 | -8%, -1%, -7% |

Under YJIT the difference is within the noise. Under ZJIT it is a loss, of a size that these rounds do not settle.

### The background

Plan 11 made the PPU draw the background at the end of each frame. In turns with the commit before (`eb4e94f`), 5 runs
in each round, in millions of machine cycles a second:

| Configuration | Before | After |
|---|---|---|
| yjit | 31.9, 32.4, 32.0 | 15.3, 15.2, 14.1 |
| zjit | 9.2, 9.0, 9.1 | 3.8, 3.7, 3.7 |
| interpreter | 4.1, 4.1, 4.2 | 2.6, 2.6, 2.6 |

Under YJIT a frame went from about 0.55 to 1.15 ms, and the 0.6 ms between them is what drawing takes when it is
measured alone. These ROMs do almost nothing in a frame but run instructions. Real time allows 16.7 ms for
a frame.

Drawing alone, a whole frame of random tiles, the median of 5 times 200 frames, in ms a frame:

| Way of drawing | YJIT | ZJIT | No JIT |
|---|---:|---:|---:|
| whole tiles, no fine scroll | 0.59 | 2.54 | 2.65 |
| whole tiles, fine scroll of 3 | 0.64 | 2.85 | not measured |
| dot by dot | 0.88 | 3.58 | 7.34 |
| dot by dot, and asked to catch up at every dot | 1.68 | 5.06 | not measured |

- **The whole-tile path takes a third less time under YJIT**, and less than half with no JIT. It stays.
- **With whole tiles, ZJIT gains almost nothing over no JIT**; dot by dot, it takes half of the time. Its own
  statistics say why it is slow: 98% of the calls that it could not make directly had no profile, the record of which
  objects a call has met. It was not looked into further (plan 24).

### The window

Plan 12 added the window. In turns with the commit before (`34ca3e9`), 3 rounds of `bench:cpu`, whose ROMs have no
window, in millions of machine cycles a second:

| Configuration | Before | After |
|---|---|---|
| yjit | 14.8, 15.4, 15.5 | 14.4, 13.4, 14.6 |
| zjit | 3.6, 3.8, 3.6 | 3.5, 3.5, 3.4 |

Drawing alone, under YJIT, in ms a frame, in the same three rounds:

| Way of drawing | Before | After |
|---|---|---|
| whole tiles, no window | 0.64, 0.62, 0.62 | 0.71, 0.66, 0.68 |
| dot by dot, and asked to catch up at every dot | 1.79, 1.75, 1.75 | 2.27, 2.06, 2.14 |

- **To draw the background now takes about 0.06 ms more a frame**, or a tenth, even with no window: before each tile the
  renderer has to ask whether the window starts in it.
- **How it asks matters.** `start.between?(position, position + 7)` took 0.72 ms a frame, and the same test with `<` and
  `>=` took 0.63, in the same round. A `between?` with constant limits, on the line before it, costs nothing that can be
  measured. The second form stays.
- Putting the window's test in the fetcher inside a single `if` gained nothing, and was dropped.

### The objects

Plan 13 added the objects and the OAM DMA. In turns with the commit before (`d5728b4`), 3 rounds of `bench:cpu`, whose
ROMs show no object, in millions of machine cycles a second:

| Configuration | Before | After |
|---|---|---|
| yjit | 15.1, 13.9, 14.8 | 12.5, 13.1, 13.9 |
| zjit | 3.5, 3.3, 3.5 | 4.0, 4.1, 4.4 |

A whole frame of two test ROMs, under YJIT, in ms:

| ROM | Before | After |
|---|---|---|
| Blargg's `halt_bug`, with no object | 2.54, 2.65, 2.50 | 2.60, 2.31, 2.34 |
| `dmg-acid2`, with objects in most lines | 1.10, 1.16, 1.08 | 1.89, 1.75, 1.72 |

- **`bench:cpu` does about 10% less under YJIT**, some 0.1 ms a frame. The likely cause is the search, which now runs
  in every line, with or without objects. ZJIT gained instead, and it was not looked into.
- **How the search is written matters.** With one method called for each of the 40
  objects, a frame of `halt_bug` took 3.1 ms. A loop that calls nothing until it finds an object took 2.3, and stays.
- **The tiles under an object go dot by dot**, which is what makes `dmg-acid2` slower. A way of drawing them 8 pixels at
  a time was not tried: plan 14 changes the time of those tiles.
- **A boolean in each access of the bus, for the OAM DMA, costs nothing that can be measured**: 15.0, 14.9, 14.3 and
  14.2 million cycles a second with it, in turns with 15.3, 14.7, 13.1 and 14.4 with none. A sum in the `case` instead
  of the test was not faster.

### The length of a line

Plan 14 made the renderer say when each line ends, and read each object in its own dots. In turns with the commit before
(`3c04e0e`), 3 rounds of `bench:cpu`, in millions of machine cycles a second:

| Configuration | Before | After |
|---|---|---|
| yjit | 13.2, 11.7, 13.2 | 13.2, 14.2, 15.0 |
| zjit | 3.9, 4.2, 3.9 | 5.2, 5.4, 4.9 |

A whole frame of two test ROMs, under YJIT, in ms:

| ROM | Before | After |
|---|---|---|
| Blargg's `halt_bug`, with no object | 2.76, 2.51, 2.50 | 2.39, 2.36, 2.36 |
| `dmg-acid2`, with objects in most lines | 1.87, 2.08, 1.92 | 2.81, 2.46, 3.10 |

The computer was not quiet, and some runs varied by 20%. What follows is larger than that, or was seen in every round.

- **One question for many tiles.** Before each tile the line has to know whether an object or the window is in its way.
  To ask it once, for all the tiles up to the first thing in the way, took 14% off a frame of `halt_bug` and 8% off one
  of `dmg-acid2`, in turns with a question for each tile. It stays, and pays for the rest of the plan.
- **A line with objects costs more**, because the dots in which one is read are drawn one by one.

### Whole frames

Plan 19 measures games, and not test programs of the CPU. The first numbers, one run of each:

| Workload | YJIT | ZJIT | No JIT |
|---|---:|---:|---:|
| `fairylake` | 1056 | 484 | 170 |
| `pokemon-red` | 780 | 420 | 149 |
| `king-of-fighters-95` | 373 | 188 | 78 |
| `king-of-fighters-96` | 379 | 183 | 77 |

In frames a second; the console makes 59.73. The digests are equal in the three ([table](#whole-frames-plan-19)).

**How far to trust a number.** The computer is a laptop whose processor reaches 97 °C under this load, and then slows
itself down. A single run moves by 4%, and now and then one is 20% off. Four sessions under YJIT, the first two of 3
rounds and the others of 5, in frames a second:

| Workload | Session 1 | Session 2 | Session 3 | Session 4 |
|---|---:|---:|---:|---:|
| `fairylake` | 1104 | 1065 | 1047 | 1058 |
| `pokemon-red` | 802 | 808 | 784 | 794 |
| `king-of-fighters-95` | 388 | 389 | 374 | 386 |
| `king-of-fighters-96` | 378 | 374 | 368 | 374 |

So two sessions may differ by more than 5%, and only a comparison in turns decides anything. The code was compared with
itself, in 5 rounds, by `rake 'bench:compare[HEAD]'`, twice. The medians were -0.8%, +1.4%, +0.4% and +0.4% the first
time, and -1.0%, +2.8%, -0.3% and +0.4% the second ([table](#the-code-compared-with-itself-plan-19)); single rounds went
from -23% to +22%. So the median of 5 rounds may be almost 3% wrong. A change of less than 5%, or whose rounds do not
agree, is measured again before it is believed.

**Where the time goes**, under YJIT, by `rake profile:frames`. "-" is a method that is not among the 25 that take the
most in that workload:

| Component | `fairylake` | `pokemon-red` | `king-of-fighters-95` | `king-of-fighters-96` |
|---|---:|---:|---:|---:|
| ppu | 96.1% | 78.0% | 71.3% | 71.5% |
| cpu | 1.4% | 9.6% | 10.7% | 10.7% |
| console | 0.7% | 6.7% | 9.0% | 9.2% |
| bus | 0.7% | 3.4% | 4.8% | 4.3% |
| mappers | 0.2% | 2.2% | 3.9% | 4.0% |
| all the others | 0.8% | 0.1% | 0.2% | 0.2% |

| Method | `fairylake` | `pokemon-red` | `king-of-fighters-95` | `king-of-fighters-96` |
|---|---:|---:|---:|---:|
| `Ppu::PixelMixer#put_tile` | 23.2% | 15.9% | 6.9% | 6.8% |
| `Ppu::LineDrawer#draw_dot` | 8.8% | 5.6% | 8.5% | 8.3% |
| `Ppu::LineDrawer#draw_until` | 1.7% | 3.2% | 7.1% | 6.7% |
| `Console#run_frame` | - | 3.9% | 5.6% | 5.9% |
| `Ppu::PixelMixer#put_pixel` | 3.0% | 2.7% | 4.5% | 4.8% |
| `Ppu::ObjectSearch#look_until` | 2.8% | 3.9% | 3.1% | 3.0% |
| `Ppu::BackgroundFetcher#fetch_tile` | 5.2% | 4.4% | 1.4% | 1.3% |
| `Ppu::BackgroundFetcher#row_address` | 4.6% | 3.9% | 1.6% | 1.7% |
| `Ppu::LineDrawer#take_pixel` | 3.7% | 2.1% | 2.5% | 2.6% |
| `Ppu::LineDrawer#draw_tile` | 4.2% | 3.4% | 1.4% | 1.2% |

- **The PPU is spread over many small methods**, and most of them are of the path that draws dot by dot. Whole tiles
  (`put_tile`, `draw_tile` and `fetch_tile`) are a tenth of the time in the fights, and a quarter to a third in the
  other two.
- What a profile gives to a method is approximate: a JIT may put a small method inside the one that calls it, and the
  time then goes to the caller.

**How many interpreted frames are enough for the picture**, before YJIT starts, in frames a second, in two rounds:

| Interpreted frames | `fairylake` | `king-of-fighters-95` |
|---:|---:|---:|
| 0 | 720, 719 | 304, 301 |
| 1 | 736, 737 | 312, 299 |
| 3 | 740, 718 | 307, 317 |
| 10 | 1027, 1050 | 347, 334 |
| 30 | 1059, 1030 | 375, 383 |
| 60 | 1027, 1026 | 386, 376 |
| 180 | 1058, 1056 | 376, 387 |

The CPU alone had enough with 10, and so has `fairylake`. This fight needs about 30, and the other games were not tried.
The 60 of `Frontends::Driver` stay.

**Checking the interrupts before each instruction costs about 1%, at the edge of what we can measure.** In a throwaway
commit, `Cpu#step` had the line that checks them twice, one after the other. The code with one check was 1.6%, -0.4%,
1.3% and 0.6% faster ([table](#frames-with-the-interrupts-checked-twice-plan-19)). The first check may cost more than
the second, which finds everything it needs at hand, so this is a lower limit.

### The pace of the sound card

The window follows the sound card (plan 23). These are games in a hidden window, muted, on the i7 with its own card, of
48 kHz, and PipeWire. The number at the left is the latency asked for, in thousandths of a second.

| Latency | Game | Time | Frames a second | Gaps in the sound |
|---:|---|---:|---:|---:|
| 15 | king-of-fighters-96 | 10 minutes | 59.70 | 1 |
| 4 | king-of-fighters-96 | 5 minutes | 59.71 | 1 |
| 25 | king-of-fighters-96 | 10 seconds | 53.48 | 1 |

The gap is always at the frame 60, when the JIT starts: that frame takes from 58 to 62 thousandths of a second, and the
two chunks of the stream last 33.5. Nearly all the frames come from 15 to 22 thousandths of a second after the one
before, and not 16.7 exactly, because PipeWire takes the samples in steps of about 5.

A faster card counts its samples at its own rate, and in the same time it asks for more of them. This is PulseAudio 17
with a card that plays to nowhere, in chunks a second, where 59.7 is right:

| Card | 15 | 8 | 4 |
|---|---:|---:|---:|
| 48 kHz | 60.0 | 60.0 | 60.0 |
| 88.2 kHz | 48.8 | 60.0 | 60.0 |
| 96 kHz | 45.0 | 60.0 | 60.2 |
| 192 kHz | 22.5 | 42.2 | 60.0 |

So the latency asked for is 4.

After plan 24, the three games of the user played for five minutes each, at 59.71 to 59.73 frames a second. Both King of
Fighters had the one gap of the frame 60. Pokémon Red had another, always in the frame 329: the game starts to use much
new code there, and YJIT compiles it all in that frame, in 31 thousandths of a second. It took 26 before the plan, just
short enough. From then on there was none.

### The drawing of whole games

Plan 24 started from the profile of plan 19, in which the picture took 71% to 78% of the time of a game. Each idea was
compared in turns with the code before it, under YJIT, in 3 rounds or more. The digests of the picture and of the sound
were always the same. An idea stays if it gives 3% or more in some game and makes none slower.

These are the changes of the final code, one over the other, but for the first line, which was measured with the
prototypes, over the third one:

| What changed | fairylake | pokemon-red | king-of-fighters-95 | king-of-fighters-96 |
|---|---:|---:|---:|---:|
| The 8 colours of a row of a tile are kept, and copied together | +13.8% | +14.9% | +6.1% | +5.2% |
| The address of a row is found once for its two bytes | +5.5% | +5.8% | +0.2% | +3.3% |
| All the pixels up to the next event are drawn at once | +28.4% | +18.3% | +11.8% | +10.3% |
| So is the reading of an object, and that of the first tile of the window | +9.6% | +1.3% | +11.1% | +8.6% |
| `> 0` and `< 0` instead of `positive?` and `negative?`, which are calls | +1.0% | +7.2% | +0.7% | +0.2% |
| Objects are searched only in the lines that have one | +3.2% | +5.5% | +0.4% | +0.2% |

An event is a dot in which something may change: a write to a register, the start of an object or of the window, or the
end of the line.

These were discarded:

| What was tried | fairylake | pokemon-red | king-of-fighters-95 | king-of-fighters-96 |
|---|---:|---:|---:|---:|
| Whole tiles under an object go with the others | -0.1% | -3.9% | +0.3% | +1.8% |
| The pixels under an object are mixed in one loop, with no call for each, in 5 rounds | +2.3% | +0.7% | +0.7% | +2.3% |
| The CPU runs up to the next deadline, and only then asks if the frame is over, in 5 rounds | -1.7% | -2.6% | +0.2% | +1.1% |
| The ROM is read through distances, with one operation less, in 5 rounds | -0.7% | +0.6% | +3.6% | +1.9% |
| The three reads of a tile are written out in one method | +3.7% | +1.8% | +1.8% | -2.8% |

- The third was measured twice. In the first time, fairylake had rounds of +1.0%, +7.5% and +34.5%, too far apart to say
  anything. The table has the second time.
- The +3.6% of the fourth is the middle of rounds from +0.7% to +15.4%, also too far apart, and it makes the reading of
  the ROM harder to understand.
- The fifth has +3.7% in fairylake, and makes a King of Fighters slower.

So the last three in a row did not stay, and the search stopped, as the plan says.

**A gain found an error.** The ways of drawing were compared in 80 000 scenes with random writes, and not only in the
1500 of the specs. One was different: WX changed while an object was read over the first pixel of the window. It has a
spec of its own now.

Where the time goes now, under YJIT, by `rake profile:frames`:

| Component | `pokemon-red` | `king-of-fighters-95` | `king-of-fighters-96` |
|---|---:|---:|---:|
| ppu | 54.0% | 55.6% | 59.0% |
| cpu | 14.1% | 15.0% | 13.9% |
| console | 10.5% | 11.9% | 11.5% |
| apu | 11.9% | 6.7% | 5.2% |
| bus | 5.7% | 5.6% | 5.7% |
| mappers | 3.4% | 4.7% | 4.3% |
| all the others | 0.4% | 0.5% | 0.4% |

### The Color, plan 32

**Where the time goes.** In a walk in Pokémon Crystal, under YJIT, as a share of the time:

| Part | Share |
|---|---:|
| ppu | 26.6% |
| apu | 21.7% |
| cgb, what only the Color has, most of it drawing | 18.4% |
| cpu | 11.5% |
| console | 8.0% |
| bus | 5.4% |
| interrupt_controller | 5.4% |
| mappers | 2.5% |

The surprise was `BasicObject#!=`, called by the sound, with 6.4%: the largest single method. The noise channel compared
its output before and after each step, and both are `true` or `false`. For YJIT that is a call to a method of Ruby
written in C, and a note of the noise may have thousands of steps in a frame. `==` between a number and `nil`, which the
STAT interrupt used for "no dot", is such a call too.

**How the ideas were judged.** The laptop is hot, often above 95 °C, and then the same code varies by 20% from one round
to the next. So the instructions that the processor executes in each frame were counted too. Linux counts them for a
program that asks (its call `perf_event_open`); here, only those of the emulator itself, between the start and the end
of a frame. Their number hardly changes from run to run. It is not the time, because one instruction may take longer
than another, so the change that was kept was then timed,
[in turns](#frames-the-color-pass-against-the-code-before). In thousands a frame:

| Idea | pokemon-crystal | cpu-instructions | pokemon-red | king-of-fighters-95 | king-of-fighters-96 | fairylake | Verdict |
|---|---:|---:|---:|---:|---:|---:|---|
| before | 28 257 | 28 207 | 12 037 | 27 515 | 28 390 | 8 165 | |
| no call to compare, in the noise and in the STAT interrupt | 24 965 | 28 207 | 12 027 | 27 291 | 28 306 | 8 122 | **kept**: -11.7% in Pokémon Crystal |
| that, and a `while` in the place of `each` over the devices | 24 911 | 28 199 | 12 026 | 27 294 | 28 306 | 8 117 | discarded: 0.2% |
| that, and the devices skipped when none has anything to do yet | 24 345 | 28 199 | 12 024 | 27 547 | 28 300 | 8 087 | discarded: -2.5% in one game, nothing in the others |
| that, and work RAM by distances (`window_distances` of plan 09) | 24 947 | 27 935 | 12 017 | 27 257 | 28 282 | 8 119 | discarded: 1% at most |

The kept change first asked `@high ? !was_high : was_high`. The review found that `==` between booleans is no call, only
`!=` is, so the code says `return if @high == was_high`, with the same gain.

The loop stopped there: three ideas discarded, and the target met.

### The Color in a window

Pokémon Crystal in a hidden window, muted, at the pace of the sound card, as in
[plan 23](#the-pace-of-the-sound-card), with the laptop between 87 and 100 °C:

| Program | Time | Frames a second | Gaps in the sound |
|---|---:|---:|---:|
| pokemon-crystal | 5 minutes | 59.67 | 4 |
| pokemon-crystal, again | 5 minutes | 59.67 | 3 |
| cpu-instructions, most of it at double speed | 21 seconds | 59.71 | 1 |

One gap is always that of the frame 60, when the JIT starts. Each of the others costs about 90 thousandths of a second,
and they explain all that is missing to 59.73. They come from frames that take more than 25 thousandths of a second,
where the usual is 2. With no window, two kinds were seen:

- **YJIT compiles new code** in the frames 219, 237 and 700, always the same, for 10 to 24 thousandths of a second.
- **The processor stalls.** In two frames of a five-minute run, in other places each time, the emulator executed as many
  instructions as always, but they took 12 to 20 times as many cycles. There was no garbage collection and no
  compilation in them, and the longest collection of the whole run took 3 thousandths. Nothing in the emulator explains
  it, and the cause was not found.

### ZJIT with more profiles

ZJIT looks at how a method runs a few times before it compiles it. `--zjit-num-profiles` says how many. In frames a
second, in 3 rounds, with the JIT started late, on Ruby 4.0.10:

| Profiles | king-of-fighters-96 | pokemon-red |
|---|---|---|
| as it comes | 225, 214, 217 | 632, 600, 608 |
| 5 | 222, 215, 215 | 564, 607, 617 |
| 20 | 238, 237, 232 | 617, 615, 591 |
| 50 | 275, 284, 283 | 684, 682, 685 |
| 200 | 267, 283, 278 | 661, 685, 660 |

So 50 gives +30% and +13%, and more gives nothing. YJIT ran the same games at 454 and 1133, so it stayed the default.
On Ruby 4.1.0 the 50 profiles still give 17% in both King of Fighters and 7% in Pokémon Crystal and
`cpu-instructions`, and nothing clear in the two fastest ([the table](#whole-frames-plan-39)).
Ruby takes this option only when it starts. Whoever wants to play with ZJIT can write
`RUBYOPT='--zjit-disable --zjit-num-profiles=50'` before the command, and `--jit zjit` after it.

### Ruby 4.1, plan 39

Ruby 4.1.0 came out on 2026-12-25, and its notes say that ZJIT got faster. So the same code of the emulator ran on both
Rubies, in turns, in one session. Frames a second, the median of 3 rounds on 4.1.0, of 2 for YJIT on 4.0.10, and a
single run for ZJIT on 4.0.10:

| Workload | YJIT 4.0.10 | YJIT 4.1.0 | Change | ZJIT 4.0.10 | ZJIT 4.1.0 | Change |
|---|---:|---:|---:|---:|---:|---:|
| fairylake | 1760 | 1717 | -2% | 749 | 2173 | +190% |
| pokemon-red | 1138 | 1363 | +20% | 609 | 1583 | +160% |
| king-of-fighters-95 | 464 | 619 | +33% | 212 | 682 | +221% |
| king-of-fighters-96 | 456 | 641 | +41% | 216 | 689 | +219% |
| pokemon-crystal | 484 | 556 | +15% | 216 | 585 | +171% |
| cpu-instructions | 533 | 556 | +4% | 189 | 506 | +167% |

The 2% of fairylake is within its spread. The pictures and the sound were the same in every run.

**The stalls.** A mean says nothing of the frames in which the JIT compiles. This is the slowest frame from the start of
the JIT on, in thousandths of a second, over 3 rounds on 4.1.0. A frame has 16.7, and the sound that waits for the card
lasts 33.5:

| Workload | YJIT | ZJIT | ZJIT with 50 profiles |
|---|---:|---:|---:|
| fairylake | 64 to 69 | 70 to 77 | 71 to 77 |
| pokemon-red | 41 to 44 | 120 to 123 | 120 to 122 |
| king-of-fighters-95 | 47 to 48 | 156 to 162 | 146 to 155 |
| king-of-fighters-96 | 47 to 51 | 144 to 146 | 144 to 150 |
| pokemon-crystal | 79 to 91 | 150 to 153 | 153 to 154 |
| cpu-instructions | 29 to 30 | 92 to 93 | 88 to 89 |

In all the runs but one it is the frame 60, in which the JIT starts. There ZJIT was better on 4.0.10: 58 to 102
thousandths of a second in the commercial games, in a single run.

**Later stalls.** With YJIT no frame after the 60 took more than 32 thousandths of a second, so the sound in store
covers them. ZJIT stops again in the middle of the game, always in the same frames, in all 3 rounds. These are the
frames after the 60 that took more than 33.5, and how long:

| Workload | ZJIT | ZJIT with 50 profiles |
|---|---|---|
| fairylake | 105: 46 to 49 | none |
| pokemon-red | 407: 75 to 76 | 407: 71 to 73 |
| king-of-fighters-95 | 381: 68 to 70 | 488: 84 to 95 |
| king-of-fighters-96 | 483: 73 to 75 | 483: 73 to 77 |
| pokemon-crystal | 179: 71 to 77 | 179: 71 to 80 |
| cpu-instructions | 155: 59 to 60; 728: 85 to 86 | 155: 55 to 56; 728: 85 to 88 |

These runs had no window, so a gap in the sound is expected there, and was seen only in the game below.

**In the window**, hidden and muted, Pokémon Crystal at the pace of the sound card, one run each:

| JIT | Time | Frames a second | Gaps in the sound | At the frames |
|---|---:|---:|---:|---|
| YJIT | 5 minutes | 59.72 | 1 | 60 |
| ZJIT | 45 seconds | 59.53 | 2 | 60, 179 |
| ZJIT with 50 profiles | 45 seconds | 59.52 | 2 | 60, 179 |

On 4.0.10 YJIT had 3 and 4 gaps in the same five minutes. The second gap of ZJIT is at the frame 179, the one of the
table above. The first should be longer than that of YJIT, by the table of the stalls; the length of the gaps was not
measured. Nobody listened to them, and only this game was tried.

The four tables of this section came from scripts that are not in the repository. What `rake bench:frames` gives is
[below](#whole-frames-plan-39).

**The helpers with names for bytes and words**, `bits_helpers`, cost 7% to 9% on 4.0.10. On 4.1.0, for the CPU alone in
3 rounds, the median cost is 0.4% under YJIT and 2% under ZJIT, with single rounds of up to 5% and 6%. It has to be
measured on whole games before the hot paths change.

Why YJIT stayed the default then is in [plan 39](../plans/39-ruby-4-1.md#why-yjit-stays-the-default). Five days later
[plan 40](../plans/40-zjit-as-the-default.md) made it ZJIT, as the next section says.

### ZJIT without holes in the sound

Plan 40, on 2026-12-30, on Ruby 4.1.0. Before it, ZJIT was the faster and stopped the game for longer
([plan 39](#ruby-41-plan-39)). These are the hypotheses, in the order in which they were tried, by scripts that are not
kept. All the runs drew and sounded the same.

**1. A little time to compile in each frame, alone: discarded.** `RubyVM::ZJIT.max_compile_time_ns=` sets a total, and
ZJIT stops when it reaches it. Raised by 1 to 8 thousandths of a second before each frame, the slowest frame of The King
of Fighters '96 still took 122 to 147 thousandths, against 139 with no limit. The log of what ZJIT compiles says why:
ZJIT stops between two methods, and the stall was one of them, `Cpu#execute`, the table of 256 instructions. The later
stall, at the frame 483, was `execute_prefixed`, the second table.

**2. Less inlining: discarded.** With `--zjit-inline-threshold` and `--zjit-inline-budget` lower, and a limit of 4 a
frame, the slowest frame took 118 to 132 thousandths. With a single version of each method
(`--zjit-max-versions=1`) it took 25, but the game ran at a quarter of the speed.

**3. A method for each row of the two tables: kept.** Against the code before, in 3 rounds, the slowest frame with ZJIT,
in thousandths of a second:

| Workload | Before | After |
|---|---:|---:|
| fairylake | 79 | 53 |
| pokemon-red | 142 | 34 |
| king-of-fighters-96 | 149 | 44 |

The longest compilation of Pokémon Crystal is now of 3.5 thousandths.

**4. The time to compile in each frame, again: kept, with 4 thousandths of a second.** Now there are methods to stop
between. The slowest frame since the frame 60, in 2 runs of 800 frames:

| Thousandths in each frame | pokemon-crystal | king-of-fighters-95 |
|---:|---|---|
| 1 | 36, 44 | 29, 31 |
| 2 | 49, 48 | 31, 35 |
| 4 | 49, 48 | 31, 50 |
| 8 | 51, 51 | 34, 37 |
| no limit | 68, 76 | 53, 48 |

It is no ceiling: 45 thousandths were still compiled in one frame. The limit is asked only when the interpreter calls a
method. When compiled code calls one that is not compiled yet, ZJIT compiles it at once
([`function_stub_hit`](https://github.com/ruby/ruby/blob/v4.1.0/zjit/src/codegen.rs)).

**5. To start with the first frame: kept.** At the frame 60 the whole game runs, and all of it has to be compiled at
once. The first frames do little, and what there is to compile comes little by little. The gaps in the sound, worked out
with 2 thousandths of a second for the drawing, in 700 frames of each game:

| ZJIT starts at the frame | pokemon-crystal | king-of-fighters-96 |
|---:|---:|---:|
| 0, 1 or 5 | 0 | 0 |
| 15 | 3 | 1 |
| 30 | 3 | 2 |

The limit is still needed: without it Pokémon Crystal has 4 gaps in its first 15 frames. The frames 2, 3 and 4 were
tried too. Each has gaps in one of the two test programs or in Pokémon Crystal, and with the frame 0 the games have the
most to spare. The two test programs may have a gap of 1 to 3 thousandths at the start, when nothing sounds yet.

**The speed.** The laptop was hot, and equal runs differed by up to 60%, so the processor's own counters were read too:
the cycles and the instructions that it spent in each measured frame, in millions, which do not depend on how fast it
is allowed to run. YJIT with the code before the plan, against ZJIT with the code after it, the lower of 2 runs:

| Workload | YJIT, cycles | ZJIT, cycles | Change | YJIT, instructions | ZJIT, instructions |
|---|---:|---:|---:|---:|---:|
| fairylake | 2.43 | 1.88 | -23% | 8.33 | 6.76 |
| pokemon-red | 3.08 | 2.67 | -13% | 10.57 | 9.45 |
| king-of-fighters-95 | 6.60 | 5.78 | -12% | 21.82 | 19.81 |
| king-of-fighters-96 | 6.69 | 5.74 | -14% | 21.63 | 19.71 |
| pokemon-crystal | 7.59 | 6.25 | -18% | 22.49 | 19.95 |
| cpu-instructions | 7.48 | 7.23 | -3% | 28.20 | 27.47 |

The rows cost YJIT about 1% more instructions, in the two games that were counted. With no JIT, where each row is one
more call for each instruction of the console, they cost 0.1% in fairylake and 1% in The King of Fighters '96, in 2 runs
of each.

The same two in frames a second, in 5 rounds in turns, with nothing else running. The change is the median of the
rounds, and the gaps are those of the five rounds together, worked out:

| Workload | YJIT | ZJIT | Change | Slowest frame, YJIT | ZJIT | Gaps, YJIT | ZJIT |
|---|---:|---:|---:|---:|---:|---:|---:|
| fairylake | 1491 | 1941 | +28.9% | 75 ms | 30 ms | 5 | 2 |
| pokemon-red | 1195 | 1468 | +23.7% | 46 ms | 19 ms | 9 | 1 |
| king-of-fighters-95 | 586 | 588 | +0.4% | 49 ms | 18 ms | 6 | 0 |
| king-of-fighters-96 | 537 | 631 | +17.6% | 50 ms | 20 ms | 9 | 0 |
| pokemon-crystal | 495 | 550 | +11.2% | 85 ms | 30 ms | 5 | 5 |
| cpu-instructions | 493 | 520 | +5.5% | 32 ms | 25 ms | 0 | 6 |

So no workload is slower, and The King of Fighters '95 is a tie. The gaps are not gone everywhere: Pokémon Crystal has
as many as before on a hot processor, though its slowest frame is shorter, and `cpu-instructions`, a test program, has
more. The code after the plan with YJIT and with no JIT too is in [another table](#whole-frames-plan-40), of a single
round.

**More profiles, again: discarded.** With the rows, the option `--zjit-num-profiles=50` gave nothing in The King of
Fighters '96: 688 frames a second against 701, one run each.

**Spinel** still compiles the emulator, and plays the same. In fairylake it made 807 frames a second, against 2005 with
ZJIT, and 10.18 million machine cycles a second in the CPU alone, against 18.72, one run each. The day before it made
870 and 11.59, in [its own tables](spinel.md#the-numbers). Nobody looked into whether the rows cost it something, or the
heat did.

**In a window**, hidden and muted, at the pace of the sound card, five minutes of each game, with both JITs side by side
so that the conditions were the same. YJIT has the code before the plan. These are the gaps that the window counted:

| Game | YJIT | At the frames | ZJIT | At the frames |
|---|---:|---|---:|---|
| pokemon-crystal | 2 | 60, 10732 | 2 | 4171, 16675 |
| pokemon-red | 2 | 60, 329 | 0 | |
| king-of-fighters-95 | 1 | 60 | 0 | |
| king-of-fighters-96 | 3 | 60, 498, 499 | 0 | |

In a run with no window, ZJIT compiled nothing in the frames around the two of Crystal, and there was no garbage
collection, so the JIT is not the cause. They may be stalls of the processor, as those that [plan 32
found](#the-color-in-a-window). In a first try four windows played at the same time, and the processor got to 96 °C:
YJIT had 28 gaps in the four games and ZJIT 15, but Crystal had 7 with ZJIT, four of them in its first 15 frames,
against 4 with YJIT. So a computer that is much slower than this one may still hear the start.

**A second game in the same window, and a loaded state.** Frames a second in the last 1000 of 1500 frames, one run each.
These numbers are only good to see that the game is faster than the console, which makes 59.7:

| Game | What came before | YJIT | ZJIT |
|---|---|---:|---:|
| king-of-fighters-95, on the original | pokemon-crystal | 418 | 227 |
| king-of-fighters-95, on the original | pokemon-red | 399 | 249 |
| pokemon-crystal, on the Color | king-of-fighters-95 | 384 | 466 |
| pokemon-crystal, on the Color | pokemon-red and king-of-fighters-95 | 262 | 218 |
| pokemon-crystal | itself, 600 frames, and then a loaded state | 427 | 482 |
| king-of-fighters-95 | itself, 600 frames, and then a loaded state | 412 | 491 |

**This is what ZJIT does worse.** The King of Fighters '95 as the second game, in millions for each frame. The first two
rows are the medians of 3 runs, and the others are of one run each:

| What came before | How | Cycles | Instructions |
|---|---|---:|---:|
| nothing | YJIT, the code before the plan | 6.31 | 21.38 |
| nothing | ZJIT | 5.81 | 19.57 |
| pokemon-red | YJIT, the code before the plan | 9.49 | 22.73 |
| pokemon-red | ZJIT, the code before the plan, from the frame 60 | 8.94 | 26.28 |
| pokemon-red | ZJIT, from the frame 60 | 8.36 | 26.53 |
| pokemon-red | ZJIT, from the first frame | 17.51 | 54.12 |
| pokemon-red | the same, with `--zjit-max-versions=16` | 7.32 | 22.94 |
| king-of-fighters-96, with the same mapper | ZJIT, from the first frame | 7.65 | 24.82 |

ZJIT compiled `Bus#read` for the mapper of the first game, an `Mbc3`, and the second has an `Mbc1`. So almost every read
of the ROM left the compiled code: 19 million times, by `--zjit-stats`, and nearly all of those that were recorded were
there. ZJIT keeps at most 4 versions of a method, and with 16 the loss is gone, so starting early seems to use them up.
Ruby takes that option only when it starts, and the program does not start it again. To start at the frame 60 would
bring back the gaps of every first game, to help the second one, which is still 3.6 times as fast as the console. What
may help is a way of reading the ROM that does not depend on the class of the mapper. It was not tried.

### Verdicts on the variants

On Ruby 4.0.10, against the code with that change already in. "Kept" needs 3% under YJIT; what also makes the code
harder to read, or changes the architecture, is the user's to decide.

| Variant | YJIT | ZJIT | No JIT | Verdict |
|---|---:|---:|---:|---|
| `bits_helpers`: helpers with names for bytes and words | -7% | -9% | -8% | discarded: the inline operators stay on hot paths |
| `clock_in_cpu`: the clock in the CPU, not in the bus | +1% to +2%, noisy | +2% to +4% | 0% | discarded: no clear gain under YJIT. What the exact clock costs in all was not measured |
| `prefixed_by_fields`: `$CB` decoded by fields | 0% | 0% | 0% | discarded; under 4% of the instructions measured are of that table |
| `register_pairs`: BC, DE and HL as 16 bits | +3% | -3% | -2% | recommended against: at the limit, and worse in the others |
| `rare_states_in_one_flag`: one question in the place of three | +3% to +4% | +2% | +1% | recommended against: one more state to keep right, for a gain at the limit |
| `window_distances`: tables that hold distances, not starts | +5% to +7% | +2% | 0% | discarded in plan 32: 1% of the instructions at most, in whole frames |
| `flat_work_ram`: work RAM with no table of windows | +10% to +11% | +4% | +8% | discarded in plan 24: only the first model can have it, so the two would have a bus each |

The last two are two ways of making the same read cheaper. They waited for whole frames to be measured, in plans 24 and
32, because at 30 times real time the CPU is not what holds the emulator back.

## Results

### The CPU, first run

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.45 at the start; 1 rounds of 5 runs

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| interpreter | baseline | 4.42 | 421% | 4.0% |  |  |
| yjit | baseline | 31.90 | 3042% | 0.9% |  |  |
| zjit | baseline | 9.22 | 879% | 0.9% |  |  |

### The CPU, second run

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.78 at the start; 1 rounds of 5 runs

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| interpreter | baseline | 4.26 | 406% | 2.2% |  |  |
| yjit | baseline | 32.20 | 3071% | 0.7% |  |  |
| zjit | baseline | 9.22 | 879% | 0.8% |  |  |

### The JIT on from the start

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.00 at the start; 3 rounds of 3 runs

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| yjit | baseline | 31.77 | 3030% | 1.4% |  |  |
| yjit at start | baseline | 9.09 | 867% | 1.3% |  |  |
| zjit | baseline | 9.18 | 876% | 1.9% |  |  |
| zjit at start | baseline | 5.13 | 489% | 0.7% |  |  |

### Variants, under YJIT

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.02 at the start; 3 rounds of 3 runs

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| yjit | baseline | 31.88 | 3041% | 1.3% |  |  |
| yjit | bits_helpers | 29.34 | 2799% | 2.1% | -7.1% | -7.1%, -7.0%, -9.3% |
| yjit | clock_in_cpu | 32.33 | 3083% | 8.5% | +1.6% | +2.4%, -6.6%, +1.6% |
| yjit | flat_work_ram | 35.34 | 3370% | 2.4% | +10.8% | +12.5%, +10.8%, +8.9% |
| yjit | prefixed_by_fields | 31.87 | 3040% | 6.6% | +0.1% | +0.1%, +0.1%, -0.8% |
| yjit | rare_states_in_one_flag | 32.99 | 3146% | 1.4% | +3.1% | +5.1%, +3.1%, +2.6% |
| yjit | register_pairs | 32.77 | 3125% | 1.4% | +3.5% | +4.7%, +3.5%, +0.6% |
| yjit | window_distances | 33.69 | 3213% | 3.5% | +6.7% | +7.2%, +6.7%, +4.7% |

### Variants, under ZJIT and with no JIT

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.01 at the start; 2 rounds of 3 runs

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| zjit | baseline | 9.13 | 871% | 0.8% |  |  |
| zjit | bits_helpers | 8.27 | 789% | 1.1% | -9.5% | -8.8%, -10.2% |
| zjit | clock_in_cpu | 9.48 | 905% | 1.6% | +3.5% | +3.3%, +3.8% |
| zjit | flat_work_ram | 9.52 | 908% | 0.6% | +3.9% | +4.1%, +3.7% |
| zjit | prefixed_by_fields | 9.18 | 875% | 0.5% | +0.2% | +0.4%, -0.0% |
| zjit | rare_states_in_one_flag | 9.37 | 894% | 0.5% | +2.4% | +3.1%, +1.7% |
| zjit | register_pairs | 8.88 | 847% | 1.0% | -2.8% | -2.2%, -3.3% |
| zjit | window_distances | 9.31 | 888% | 1.0% | +1.7% | +2.0%, +1.4% |
| interpreter | baseline | 4.15 | 396% | 1.8% |  |  |
| interpreter | bits_helpers | 3.83 | 365% | 16.8% | -8.4% | -8.0%, -8.8% |
| interpreter | clock_in_cpu | 4.18 | 398% | 1.0% | -0.1% | +0.9%, -1.0% |
| interpreter | flat_work_ram | 4.49 | 428% | 1.3% | +7.7% | +7.4%, +8.0% |
| interpreter | prefixed_by_fields | 4.20 | 400% | 2.6% | +0.3% | -0.1%, +0.6% |
| interpreter | rare_states_in_one_flag | 4.23 | 404% | 0.3% | +1.3% | +2.0%, +0.6% |
| interpreter | register_pairs | 4.10 | 391% | 1.3% | -2.1% | -0.8%, -3.4% |
| interpreter | window_distances | 4.17 | 398% | 3.3% | -0.1% | +2.8%, -2.9% |

### The variants near the limit, again

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.72 at the start; 5 rounds of 3 runs

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| yjit | baseline | 31.81 | 3034% | 5.1% |  |  |
| yjit | flat_work_ram | 35.13 | 3350% | 10.5% | +10.3% | +3.0%, +10.8%, +12.2%, +9.5%, +10.3% |
| yjit | rare_states_in_one_flag | 32.73 | 3121% | 7.7% | +3.8% | +5.3%, -1.4%, +3.9%, +3.8%, +1.8% |
| yjit | register_pairs | 32.75 | 3123% | 3.3% | +2.9% | +1.0%, +3.1%, +3.6%, +2.8%, +2.9% |
| yjit | window_distances | 33.51 | 3195% | 4.6% | +5.3% | +3.7%, +5.1%, +6.2%, +5.3%, +5.5% |

### The clock in the CPU, again

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.21 at the start; rounds: 5, runs in each: 3

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| yjit | baseline | 30.21 | 2881% | 6.6% |  |  |
| yjit | clock_in_cpu | 31.37 | 2991% | 33.5% | +1.3% | +2.9%, -0.2%, -27.8%, +4.4%, +1.3% |
| zjit | baseline | 8.60 | 820% | 6.4% |  |  |
| zjit | clock_in_cpu | 8.53 | 813% | 9.0% | +1.8% | +4.2%, +2.4%, +1.8%, -8.3%, +1.5% |

### The CPU and the background, plan 11

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.85 at the start; rounds: 1, runs in each: 5

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| interpreter | baseline | 2.67 | 254% | 1.5% |  |  |
| yjit | baseline | 15.19 | 1449% | 14.7% |  |  |
| zjit | baseline | 3.69 | 352% | 1.7% |  |  |

### Playing in a window, plan 18

On 2026-12-24, with YJIT, on the computer of the tables above. The window was hidden, and the keys were simulated. The
speed leaves out the first 300 frames. "With no wait" is how fast it can go.

| Game | What was played | Frames | With no wait | With the pacing |
|---|---|---:|---:|---:|
| Pokémon Red | from the title to the first room | 9001 | 532 frames a second, 8.9 times the console | 59.73 frames a second, with 13% of a processor |
| The King of Fighters '95 | from the title through a fight | 6001 | 380 frames a second, 6.4 times the console | 59.73 frames a second, with 11% of a processor |

It is one run of each, to know if the games are playable, and not a comparison. There is no sound yet, and a window that
is seen may cost a little more.

### Whole frames, plan 19

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.84 at the start; rounds: 1

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Digest |
|---|---|---:|---:|---:|---:|---|
| fairylake | interpreter | 170.4 | 285% | 0.0% | 6.9 ms | `2527e2dfd41b` |
| fairylake | yjit | 1055.5 | 1767% | 0.0% | 1.2 ms | `2527e2dfd41b` |
| fairylake | zjit | 483.9 | 810% | 0.0% | 2.3 ms | `2527e2dfd41b` |
| pokemon-red | interpreter | 149.3 | 250% | 0.0% | 9.6 ms | `017934bd221c` |
| pokemon-red | yjit | 780.0 | 1306% | 0.0% | 1.9 ms | `017934bd221c` |
| pokemon-red | zjit | 420.0 | 703% | 0.0% | 3.7 ms | `017934bd221c` |
| king-of-fighters-95 | interpreter | 77.8 | 130% | 0.0% | 14.4 ms | `cf5300cd1efe` |
| king-of-fighters-95 | yjit | 373.0 | 624% | 0.0% | 4.0 ms | `cf5300cd1efe` |
| king-of-fighters-95 | zjit | 187.6 | 314% | 0.0% | 5.9 ms | `cf5300cd1efe` |
| king-of-fighters-96 | interpreter | 77.2 | 129% | 0.0% | 14.7 ms | `3dee93e9b51e` |
| king-of-fighters-96 | yjit | 379.4 | 635% | 0.0% | 2.9 ms | `3dee93e9b51e` |
| king-of-fighters-96 | zjit | 182.7 | 306% | 0.0% | 6.0 ms | `3dee93e9b51e` |

### The code compared with itself, plan 19

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.00 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures |
|---|---|---:|---:|---:|---|---|
| fairylake | yjit | 1056.2 → 1028.9 | 1.0 → 1.0 ms | -1.0% | -23.4%, +0.5%, -3.4%, -1.0%, -1.0% | the same |
| pokemon-red | yjit | 781.0 → 801.6 | 1.9 → 1.8 ms | +2.8% | +2.8%, +0.2%, -4.2%, +3.9%, +3.2% | the same |
| king-of-fighters-95 | yjit | 383.4 → 375.4 | 3.0 → 3.2 ms | -0.3% | -5.8%, +4.1%, +0.3%, -0.3%, -4.2% | the same |
| king-of-fighters-96 | yjit | 363.6 → 374.0 | 3.3 → 3.0 ms | +0.4% | -2.2%, +3.2%, +3.1%, +0.4%, +0.3% | the same |

### Frames, with the interrupts checked twice, plan 19

Before, they were checked twice; after, once, as now.

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.99 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures |
|---|---|---:|---:|---:|---|---|
| fairylake | yjit | 1040.4 → 1050.4 | 1.1 → 1.0 ms | +1.6% | -0.8%, +1.7%, +1.6%, -2.1%, +1.6% | the same |
| pokemon-red | yjit | 795.6 → 796.7 | 1.8 → 1.8 ms | -0.4% | -0.4%, -2.5%, -1.3%, +1.2%, +0.5% | the same |
| king-of-fighters-95 | yjit | 383.5 → 387.6 | 3.0 → 2.9 ms | +1.3% | +1.3%, +1.1%, +2.0%, +2.0%, -2.6% | the same |
| king-of-fighters-96 | yjit | 365.4 → 367.8 | 3.5 → 3.2 ms | +0.6% | +0.6%, +1.7%, -1.2%, +0.9%, -0.9% | the same |

### The first two channels of the sound, plan 21

Before, the sound registers did nothing. The pictures of Pokémon Red changed: it reads those registers, which used to
read `$FF`, so its code takes other paths. The first difference is in the frame 3038, when the first room appears: the
screen goes on some lines earlier. What happens in the game is the same.

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.06 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures |
|---|---|---:|---:|---:|---|---|
| fairylake | yjit | 1048.9 → 1027.0 | 1.1 → 1.1 ms | -1.4% | -5.3%, -1.2%, -1.4%, -0.4%, -4.6% | the same |
| pokemon-red | yjit | 799.2 → 768.3 | 1.9 → 1.8 ms | -3.9% | -4.0%, +28.0%, -3.9%, -5.7%, -3.5% | **others** |
| king-of-fighters-95 | yjit | 384.6 → 377.5 | 3.0 → 3.0 ms | -1.0% | -1.0%, -4.0%, -0.7%, -7.2%, +0.4% | the same |
| king-of-fighters-96 | yjit | 373.5 → 368.7 | 3.2 → 3.3 ms | -1.4% | -4.2%, -1.3%, -1.5%, +0.3%, -1.4% | the same |

### The other two channels and the filter, plan 22

The code of plan 21 gives no digest of the sound, so whether it changed is not known; it did, because it had two
channels and no filter.

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; rounds: 3

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1035.9 → 974.2 | 1.1 → 1.3 ms | -5.9% | -5.3%, -5.9%, -6.0% | the same | not known |
| pokemon-red | yjit | 770.6 → 727.9 | 1.8 → 1.9 ms | -5.7% | -5.7%, -5.9%, -4.8% | the same | not known |
| king-of-fighters-95 | yjit | 383.1 → 355.7 | 3.4 → 3.7 ms | -7.3% | -7.3%, -12.1%, -5.4% | the same | not known |
| king-of-fighters-96 | yjit | 371.7 → 353.0 | 3.0 → 3.9 ms | -5.0% | -5.0%, -4.8%, -5.5% | the same | not known |

### The first performance pass, plan 24

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.91 at the start; rounds: 3

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 954.6 → 1765.9 | 1.2 → 0.6 ms | +85.0% | +72.1%, +85.2%, +85.0% | the same | the same |
| pokemon-red | yjit | 701.3 → 1134.1 | 2.0 → 1.5 ms | +62.3% | +62.8%, +62.3%, +60.9% | the same | the same |
| king-of-fighters-95 | yjit | 356.4 → 463.7 | 3.5 → 2.9 ms | +32.0% | +33.7%, +29.7%, +32.0% | the same | the same |
| king-of-fighters-96 | yjit | 350.9 → 456.1 | 3.5 → 3.0 ms | +31.1% | +30.0%, +31.1%, +32.8% | the same | the same |

### Whole frames, plan 24

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.11 at the start; rounds: 3

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Pictures | Sound |
|---|---|---:|---:|---:|---:|---|---|
| fairylake | interpreter | 268.7 | 450% | 12.2% | 4.7 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | yjit | 1715.5 | 2872% | 2.6% | 0.7 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit | 724.0 | 1212% | 3.4% | 1.6 ms | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | interpreter | 233.8 | 392% | 2.0% | 7.3 ms | `1c17e6bf655d` | `878f7cfcc4d1` |
| pokemon-red | yjit | 1133.0 | 1897% | 5.1% | 1.5 ms | `1c17e6bf655d` | `878f7cfcc4d1` |
| pokemon-red | zjit | 606.0 | 1015% | 1.5% | 3.1 ms | `1c17e6bf655d` | `878f7cfcc4d1` |
| king-of-fighters-95 | interpreter | 95.0 | 159% | 1.5% | 13.0 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | yjit | 471.5 | 789% | 2.2% | 2.8 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit | 212.3 | 355% | 2.5% | 6.6 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | interpreter | 93.9 | 157% | 1.5% | 12.3 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | yjit | 453.9 | 760% | 0.8% | 2.9 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit | 215.2 | 360% | 0.9% | 5.9 ms | `3dee93e9b51e` | `2deab8306c8b` |

### Frames, the second model against plan 24

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.79 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1743.2 → 1733.6 | 0.6 → 0.7 ms | -1.2% | -5.1%, -1.6%, -1.2%, +1.0%, -0.1% | the same | the same |
| pokemon-red | yjit | 1146.8 → 1151.3 | 1.5 → 1.5 ms | +0.4% | -1.3%, +0.4%, +1.0%, +7.7%, -2.8% | the same | the same |
| king-of-fighters-95 | yjit | 474.1 → 472.4 | 2.7 → 2.7 ms | -0.6% | -0.6%, -0.7%, -0.3%, +1.0%, -0.8% | the same | the same |
| king-of-fighters-96 | yjit | 464.6 → 463.9 | 2.8 → 2.8 ms | -1.0% | -1.2%, -1.0%, -0.4%, +1.9%, -1.9% | the same | the same |

### Frames, the picture of the Color against plan 25

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.81 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1723.3 → 1646.2 | 0.6 → 0.8 ms | -2.9% | -2.9%, -16.4%, -2.2%, -2.7%, -4.5% | the same | the same |
| pokemon-red | yjit | 1149.9 → 1144.4 | 1.4 → 1.4 ms | -0.7% | -8.2%, +1.1%, +0.1%, -0.7%, -3.5% | the same | the same |
| king-of-fighters-95 | yjit | 469.4 → 468.0 | 2.9 → 2.8 ms | +0.4% | -2.9%, +0.4%, +6.9%, -0.7%, +0.7% | the same | the same |
| king-of-fighters-96 | yjit | 457.6 → 458.3 | 2.7 → 2.8 ms | -0.7% | -6.3%, +1.1%, -0.7%, +1.4%, -3.5% | the same | the same |

After the two fixes of the review, it was measured again in 5 rounds: -5.7%, +3.2%, -1.4% and -0.3%, with the same
digests. `fairylake` had lost in every round of both, so it had 14 rounds more: -1.3%, with rounds from -9.2% to +6.7%.
It may be about 1% slower; the others did not change.

Pokémon Crystal is not one of these workloads, because it waits for plans 28 to 30. Tried by hand, from its frame 900 to
the 2100, with YJIT: 500 frames a second, 8 times the speed of the console. It was 600 with plan 25, which drew it in
greys, with neither the attributes of the tiles nor the palettes.

### Frames, the double speed against plan 27

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.60 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1373.7 → 1382.5 | 1.1 → 1.0 ms | +5.0% | -24.9%, +5.0%, +9.0%, +37.5%, -6.1% | the same | the same |
| pokemon-red | yjit | 903.0 → 972.8 | 2.0 → 1.7 ms | +3.4% | +8.9%, -27.1%, -1.6%, +3.4%, +74.4% | the same | the same |
| king-of-fighters-95 | yjit | 355.9 → 371.2 | 4.4 → 5.1 ms | +10.6% | -36.3%, -41.5%, +10.6%, +62.8%, +19.5% | the same | the same |
| king-of-fighters-96 | yjit | 340.8 → 356.7 | 5.9 → 4.3 ms | +17.4% | -24.7%, -23.4%, +17.4%, +66.6%, +23.5% | the same | the same |

The machine was hot, and the desktop was busy, so these rounds say nothing but that the digests are equal. What such
noise cannot improve is the best of many runs. Of 9 short ones each, in turns, the best were 558 → 564 frames a second
in `pokemon-red`, and 655 → 647 in `king-of-fighters-95`: the games of the original did not change.

**What double speed costs.** The same program of the Color, a loop that never rests, takes 1.16 ms a frame at normal
speed and 1.96 ms at double speed, with YJIT, on the same busy machine: 69% more, for twice as many instructions.
Drawing and the sound cost the same in both. That is still 509 frames a second, 8.5 times the speed of the console.

### Frames, the DMA to video RAM against plan 28

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 2.23 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1271.2 → 1371.0 | 1.7 → 0.9 ms | +2.0% | +19.8%, -0.5%, -0.2%, +2.0%, +35.4% | the same | the same |
| pokemon-red | yjit | 833.9 → 944.9 | 2.2 → 1.8 ms | +16.6% | +25.2%, -30.8%, +16.6%, +71.4%, -11.3% | the same | the same |
| king-of-fighters-95 | yjit | 385.2 → 357.3 | 5.5 → 3.9 ms | -3.0% | -3.0%, -22.8%, +20.8%, +26.5%, -9.4% | the same | the same |
| king-of-fighters-96 | yjit | 361.5 → 331.6 | 3.8 → 6.4 ms | -8.3% | -25.6%, -6.3%, +26.4%, -8.3%, -14.9% | the same | the same |

The machine was hot, between 76 and 98 °C, and the rounds say nothing but that the digests are equal. So again the best
of 8 short runs each, in turns, on the frames 200 to 700, after the corrections of the review: 1439 → 1439 frames a
second in `fairylake`, 702 → 701 in `pokemon-red`, 838 → 838 in `king-of-fighters-95` and 953 → 950 in
`king-of-fighters-96`. The games of the original did not change.

### Frames, the Color pass against the code before

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.82 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1619.0 → 1636.5 | 0.7 → 0.7 ms | +1.1% | +0.7%, +1.1%, +1.8%, +3.3%, -3.3% | the same | the same |
| pokemon-red | yjit | 1062.0 → 1063.2 | 1.6 → 1.6 ms | +0.2% | -4.8%, +0.2%, +2.0%, +3.6%, -3.0% | the same | the same |
| king-of-fighters-95 | yjit | 439.6 → 443.6 | 3.0 → 2.8 ms | +0.4% | +0.4%, -0.0%, +4.5%, -1.0%, +3.3% | the same | the same |
| king-of-fighters-96 | yjit | 430.6 → 441.3 | 3.0 → 2.8 ms | +1.2% | +3.6%, +1.2%, +4.0%, -0.5%, -0.3% | the same | the same |
| pokemon-crystal | yjit | 416.1 → 471.3 | 3.0 → 2.7 ms | +13.4% | +11.1%, +18.2%, +14.1%, +2.4%, +13.4% | the same | the same |
| cpu-instructions | yjit | 494.1 → 506.6 | 2.4 → 2.3 ms | +2.5% | -7.7%, +2.5%, +7.6%, +9.8%, -2.4% | the same | the same |

Pokémon Crystal is 13% faster, in all the rounds. The others did not change: their rounds go both ways.

### Frames, the games of the original against plan 24

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.47 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1717.3 → 1681.2 | 0.6 → 0.6 ms | -1.9% | -2.2%, -1.7%, -5.9%, -1.9%, +1.1% | the same | the same |
| pokemon-red | yjit | 1109.9 → 1090.0 | 1.5 → 1.5 ms | -0.8% | -0.8%, +0.8%, -3.6%, -12.2%, +0.6% | the same | **others** |
| king-of-fighters-95 | yjit | 453.3 → 458.7 | 2.9 → 2.7 ms | -1.8% | -1.8%, -1.9%, +2.4%, -1.7%, -2.6% | the same | the same |
| king-of-fighters-96 | yjit | 440.9 → 434.2 | 3.0 → 2.8 ms | -1.2% | -3.1%, +1.1%, +0.6%, -1.2%, -4.4% | the same | the same |

Since the first performance pass came all that the Color needs. It cost the games of the original from 1% to 2%. The
sound of Pokémon Red changed on purpose in [plan 31](../plans/31-cgb-sound.md#what-was-done).

### Whole frames, plan 32

ruby 4.0.10 (2026-11-19 revision a704b7cd95) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.37 at the start; rounds: 3

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Pictures | Sound |
|---|---|---:|---:|---:|---:|---|---|
| fairylake | interpreter | 250.8 | 420% | 11.0% | 4.2 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | yjit | 1629.7 | 2729% | 5.1% | 0.7 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit | 694.4 | 1163% | 3.0% | 1.5 ms | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | interpreter | 218.9 | 366% | 6.2% | 7.8 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | yjit | 1082.5 | 1812% | 3.7% | 1.6 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | zjit | 564.8 | 946% | 1.5% | 3.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| king-of-fighters-95 | interpreter | 87.0 | 146% | 3.5% | 13.8 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | yjit | 442.2 | 740% | 1.1% | 2.9 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit | 205.4 | 344% | 0.6% | 6.5 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | interpreter | 89.4 | 150% | 3.6% | 13.1 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | yjit | 430.2 | 720% | 1.5% | 2.9 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit | 201.2 | 337% | 0.5% | 6.3 ms | `3dee93e9b51e` | `2deab8306c8b` |
| pokemon-crystal | interpreter | 80.9 | 135% | 1.3% | 15.5 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | yjit | 469.7 | 786% | 0.8% | 2.7 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | zjit | 204.8 | 343% | 0.9% | 6.2 ms | `b4be5661bd06` | `8c6c30d50a58` |
| cpu-instructions | interpreter | 78.2 | 131% | 0.3% | 13.1 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | yjit | 518.6 | 868% | 2.1% | 2.2 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | zjit | 173.7 | 291% | 2.0% | 6.9 ms | `754cbf8d6666` | `61c029fc45da` |

### Whole frames, plan 39

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.53 at the start; rounds: 3

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Pictures | Sound |
|---|---|---:|---:|---:|---:|---|---|
| fairylake | yjit | 1703.7 | 2852% | 3.9% | 0.7 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit | 2172.3 | 3637% | 4.1% | 0.5 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit with 50 profiles | 2136.5 | 3577% | 6.1% | 0.5 ms | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | yjit | 1323.3 | 2216% | 3.8% | 1.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | zjit | 1538.2 | 2575% | 3.3% | 1.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | zjit with 50 profiles | 1567.9 | 2625% | 2.9% | 1.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| king-of-fighters-95 | yjit | 616.4 | 1032% | 3.1% | 2.1 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit | 672.5 | 1126% | 3.6% | 2.1 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit with 50 profiles | 786.3 | 1317% | 3.0% | 1.6 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | yjit | 617.4 | 1034% | 4.2% | 2.0 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit | 655.5 | 1098% | 2.6% | 2.6 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit with 50 profiles | 763.9 | 1279% | 2.1% | 1.9 ms | `3dee93e9b51e` | `2deab8306c8b` |
| pokemon-crystal | yjit | 543.9 | 911% | 1.0% | 2.4 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | zjit | 573.7 | 960% | 3.5% | 2.3 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | zjit with 50 profiles | 615.8 | 1031% | 4.4% | 2.1 ms | `b4be5661bd06` | `8c6c30d50a58` |
| cpu-instructions | yjit | 544.5 | 912% | 4.9% | 2.1 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | zjit | 517.6 | 867% | 2.0% | 2.1 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | zjit with 50 profiles | 553.4 | 926% | 3.4% | 2.0 ms | `754cbf8d6666` | `61c029fc45da` |

### Whole frames with no JIT, plan 39

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.15 at the start; rounds: 1

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Pictures | Sound |
|---|---|---:|---:|---:|---:|---|---|
| fairylake | interpreter | 244.0 | 409% | 0.0% | 4.3 ms | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | interpreter | 209.8 | 351% | 0.0% | 8.1 ms | `1c17e6bf655d` | `b0ba049725d6` |
| king-of-fighters-95 | interpreter | 86.0 | 144% | 0.0% | 14.1 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | interpreter | 87.3 | 146% | 0.0% | 14.2 ms | `3dee93e9b51e` | `2deab8306c8b` |
| pokemon-crystal | interpreter | 81.1 | 136% | 0.0% | 15.6 ms | `b4be5661bd06` | `8c6c30d50a58` |
| cpu-instructions | interpreter | 79.3 | 133% | 0.0% | 14.1 ms | `754cbf8d6666` | `61c029fc45da` |

### The CPU, plan 39

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.01 at the start; rounds: 1, runs in each: 5

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| interpreter | baseline | 2.72 | 260% | 1.0% |  |  |
| yjit | baseline | 20.79 | 1983% | 0.8% |  |  |
| zjit | baseline | 17.35 | 1655% | 0.7% |  |  |

### After the logo, plan 33

How fast a game is after a boot ROM, against the same game started without one: 1200 frames, from the frame 400 of the
game on, with YJIT, in 3 rounds in turns. The number is the median, in frames a second. The table was made by a script
that is not kept.

| Game | Console | No boot ROM | After SameBoy's | Change |
|---|---|---:|---:|---:|
| pokemon-red | DMG | 1014.1 | 991.4 | -2.2% |
| pokemon-crystal | Color | 517.9 | 507.3 | -2.0% |
| pokemon-red | Color, Non-CGB mode | 935.9 | 825.9 | -11.8% |
| king-of-fighters-95 | Color, Non-CGB mode | 911.2 | 806.9 | -11.4% |

A game of the original on the Color loses 11% to 12%. YJIT compiles the drawing while the logo is there, with the
classes of CGB mode, and then the same lines of code meet those of Non-CGB mode too. Starting YJIT only at the hand-over
would give it back, but the logo would run with no JIT. It is still 13 times the real time, so nothing was done.

### After a state is loaded, plan 34

How fast a game goes on after `Console#restore`, against one that nobody stopped, with YJIT. The table was made by a
script that is not kept. Each number is the median of 3 runs of 1500 frames, in frames a second.

| Game | Never stopped | Restored, in the first console of the program | Never stopped | Restored, in the second |
|---|---:|---:|---:|---:|
| pokemon-crystal | 575.5 | 423.2 (-26%) | 602.5 | 565.0 (-6%) |
| king-of-fighters-95 | 885.7 | 717.5 (-19%) | 897.6 | 871.5 (-3%) |

The objects of a class are kept in two ways. Ruby does not know how many variables the first one will have, so they go
to a place outside it; those that come later have them inside. `Marshal` makes objects of the second kind, and the code
that YJIT had compiled for the first is of no use for them. A second console has the second kind from the start.

What is left goes away: it is the time that YJIT takes to compile some code again. In the 2000 frames after those, the
restored games were 1% slower than the others, less than what two runs of the same differ.

To save took from 4 to 18 thousandths of a second, and to load from 2 to 11, at the moments and in the games that were
tried, without the time of the disk. A frame has 16.7, so a save may delay one. A state had from 9 to 40 KiB.

### A second game in the same window, plan 36

How fast a game is after others in the same program, against the same game alone, with YJIT. The table was made by a
script that is not kept. The numbers are the lowest and the highest that were seen, in frames a second.

| Game | Alone | After others | What came before |
|---|---:|---:|---|
| pokemon-crystal, on the Color | 603 to 620 | 473 to 480 | king-of-fighters-95, on the original |
| pokemon-crystal, on the Color | 603 to 620 | 380 to 463 | pokemon-red and king-of-fighters-95, on the original |
| king-of-fighters-95, on the original | 819 to 830 | 591 to 604 | pokemon-crystal, on the Color |

A game on the other console is 20% to 38% slower. The two consoles have parts of different classes in the same places,
and what YJIT compiled for one kind has to ask, from then on, which kind it has. To play a little on both consoles
before the first game does not help: that game is then as slow as the second. It was accepted, because the slowest is
six times as fast as the real console.

The previews play before the JIT starts, and there they are fast enough: 97 frames a second for pokemon-crystal, and 166
or more for the games of the original. To prepare one took from 53 to 124 thousandths of a second.

### Spinel, plan 38: CPU

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 2.18 at the start; rounds: 3, runs in each: 3

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| interpreter | baseline | 2.88 | 275% | 2.8% |  |  |
| yjit | baseline | 20.00 | 1907% | 8.2% |  |  |
| zjit | baseline | 17.23 | 1644% | 5.9% |  |  |
| spinel | baseline | 11.03 | 1052% | 6.5% |  |  |
| spinel with types | baseline | 15.41 | 1470% | 7.0% |  |  |
| spinel with types and wrapping integers | baseline | 16.36 | 1560% | 2.1% |  |  |

### Spinel, plan 38: frames

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.07 at the start; rounds: 3

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Pictures | Sound |
|---|---|---:|---:|---:|---:|---|---|
| fairylake | interpreter | 244.2 | 409% | 2.6% | 4.4 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | yjit | 1627.8 | 2725% | 1.7% | 0.7 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit | 2127.8 | 3563% | 5.6% | 0.5 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | spinel | 916.3 | 1534% | 0.5% | 1.2 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | spinel with types | 1493.8 | 2501% | 1.7% | 0.9 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | spinel with types and wrapping integers | 1534.6 | 2569% | 1.5% | 0.9 ms | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | interpreter | 213.6 | 358% | 2.9% | 7.9 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | yjit | 1340.9 | 2245% | 1.5% | 1.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | zjit | 1581.2 | 2647% | 4.6% | 1.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | spinel | 757.7 | 1269% | 1.6% | 2.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | spinel with types | 1123.8 | 1881% | 6.8% | 2.3 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | spinel with types and wrapping integers | 1146.6 | 1920% | 3.7% | 2.3 ms | `1c17e6bf655d` | `b0ba049725d6` |
| king-of-fighters-95 | interpreter | 88.8 | 149% | 2.5% | 13.7 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | yjit | 593.1 | 993% | 7.5% | 2.2 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit | 669.6 | 1121% | 3.7% | 2.2 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | spinel | 336.5 | 563% | 3.5% | 3.4 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | spinel with types | 536.4 | 898% | 0.7% | 2.6 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | spinel with types and wrapping integers | 535.2 | 896% | 6.0% | 2.6 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | interpreter | 89.3 | 150% | 0.2% | 13.2 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | yjit | 635.4 | 1064% | 1.9% | 2.0 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit | 675.4 | 1131% | 2.8% | 2.0 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | spinel | 342.0 | 573% | 1.8% | 3.4 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | spinel with types | 521.1 | 872% | 2.3% | 2.5 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | spinel with types and wrapping integers | 518.5 | 868% | 1.2% | 2.5 ms | `3dee93e9b51e` | `2deab8306c8b` |
| pokemon-crystal | interpreter | 79.8 | 134% | 5.8% | 16.1 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | yjit | 547.6 | 917% | 3.8% | 2.3 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | zjit | 570.1 | 955% | 1.4% | 2.3 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | spinel | 373.6 | 626% | 0.6% | 3.5 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | spinel with types | 444.2 | 744% | 1.9% | 3.2 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | spinel with types and wrapping integers | 447.4 | 749% | 0.7% | 3.3 ms | `b4be5661bd06` | `8c6c30d50a58` |
| cpu-instructions | interpreter | 79.9 | 134% | 4.9% | 14.2 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | yjit | 542.8 | 909% | 3.1% | 2.1 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | zjit | 521.3 | 873% | 2.0% | 2.0 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | spinel | 316.9 | 531% | 3.0% | 3.4 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | spinel with types | 518.9 | 869% | 10.8% | 2.2 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | spinel with types and wrapping integers | 526.0 | 881% | 1.4% | 2.0 ms | `754cbf8d6666` | `61c029fc45da` |

### The type seeds of Spinel, plan 38

The core compiled by Spinel 2026.12.22.1, told more types or fewer, in 5 rounds in turns, on 2026-12-27. The table was
made by a script that is not kept. The first line is the speed, in frames a second, with a seed for every instance
variable. The others are the median of the changes against it, round by round, and between brackets the worst and the
best round. The pictures and the sound were always the same ([what a type seed is](spinel.md#the-type-seeds)).

| Seeds | fairylake | king-of-fighters-95 | pokemon-crystal | Kept |
|---|---:|---:|---:|---|
| Of every instance variable | 1466.7 | 517.4 | 445.8 | |
| Only of those that Spinel does not find out by itself | -1.9% (-6.1, +5.3) | +0.8% (-6.6, +4.4) | -2.5% (-12.0, +0.2) | yes: half the file |
| The same, checked while the program runs | -3.3% (-4.5, +2.4) | -0.1% (-17.3, +7.2) | -1.3% (-10.1, 0.0) | only to check |
| Of the variables and of every method | -5.5% (-12.6, -1.9) | +1.0% (-5.2, +2.4) | +0.8% (-6.0, +1.1) | no |
| Of the variables, and the methods of the bus and the mappers | -3.8% (-11.9, +5.1) | +3.1% (-3.0, +3.4) | +1.6% (-8.4, +4.0) | no |
| Those, and the methods of the CPU and the console | +0.3% (-1.4, +1.7) | +2.2% (-6.1, +2.9) | -0.6% (-8.2, +4.2) | no |
| Those, and the methods that draw | -1.2% (-13.3, +2.6) | +0.8% (-3.1, +9.0) | -0.8% (-8.7, +2.9) | no |
| Of the variables, and the lists of true and false | +1.9% (-11.0, +6.9) | +1.7% (-15.1, +5.8) | -1.4% (-19.4, +2.2) | no |

### Two lines that Spinel compiles too, plan 38: frames, compared with c6093e1

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.61 at the start; rounds: 5

| Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures | Sound |
|---|---|---:|---:|---:|---|---|---|
| fairylake | yjit | 1643.0 → 1645.7 | 0.7 → 0.6 ms | -0.4% | -0.4%, +0.5%, +1.5%, -1.4%, -1.9% | the same | the same |
| pokemon-red | yjit | 1277.3 → 1296.3 | 1.2 → 1.2 ms | +1.3% | -0.2%, -0.8%, +1.5%, +4.0%, +1.3% | the same | the same |
| king-of-fighters-95 | yjit | 621.9 → 614.8 | 2.1 → 2.3 ms | -0.6% | -0.1%, -0.8%, -0.6%, -2.8%, -0.1% | the same | the same |
| king-of-fighters-96 | yjit | 619.7 → 629.1 | 2.0 → 2.1 ms | +0.0% | -3.2%, +0.0%, +1.3%, +3.3%, -0.2% | the same | the same |
| pokemon-crystal | yjit | 538.4 → 538.2 | 2.3 → 2.4 ms | -0.0% | -0.0%, -0.8%, +5.2%, +0.5%, -6.0% | the same | the same |
| cpu-instructions | yjit | 543.6 → 539.8 | 2.0 → 2.0 ms | -1.9% | -0.3%, -2.4%, -1.9%, +0.6%, -3.1% | the same | the same |

### Where Spinel loses the types

With integers that wrap, in 5 rounds in turns, on 2026-12-29, with a script that is not kept. The first line is the
speed, in frames a second, with the seeds of plan 38. The others are the median of the changes against it, and between
brackets the worst and the best round. The pictures and the sound were always the same
([what it means](spinel.md#where-the-types-are-lost)). A first run, right after two compilations, gave the same order
with rounds of -26% to +83%, and was thrown away.

| Seeds | fairylake | king-of-fighters-95 | pokemon-red | Kept |
|---|---:|---:|---:|---|
| Of plan 38 | 1522.3 | 533.5 | 1096.4 | |
| Also of the cartridge, and of the mappers that no game uses | +2.4% (-3.0, +7.6) | +14.3% (+10.6, +27.5) | +8.5% (+5.7, +11.8) | yes |
| The same, and `.to_i` after what the bus reads from its parts | +2.7% (-3.5, +8.4) | +25.0% (+12.2, +37.8) | +17.7% (-7.0, +22.1) | no: it changes `lib/` |

### Spinel, with more type seeds: CPU

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 0.98 at the start; rounds: 3, runs in each: 3

| Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
|---|---|---:|---:|---:|---:|---|
| interpreter | baseline | 2.93 | 279% | 6.8% |  |  |
| yjit | baseline | 21.26 | 2028% | 5.8% |  |  |
| zjit | baseline | 18.16 | 1731% | 5.8% |  |  |
| spinel | baseline | 11.59 | 1105% | 6.4% |  |  |
| spinel with types | baseline | 16.62 | 1585% | 2.7% |  |  |
| spinel with types and wrapping integers | baseline | 16.59 | 1582% | 7.8% |  |  |

### Spinel, with more type seeds: frames

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.01 at the start; rounds: 3

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Pictures | Sound |
|---|---|---:|---:|---:|---:|---|---|
| fairylake | interpreter | 259.5 | 434% | 7.1% | 4.0 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | yjit | 1596.6 | 2673% | 6.9% | 0.7 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit | 2007.1 | 3360% | 2.3% | 0.5 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | spinel | 869.8 | 1456% | 1.9% | 1.3 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | spinel with types | 1460.0 | 2445% | 4.6% | 0.9 ms | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | spinel with types and wrapping integers | 1570.1 | 2629% | 7.2% | 0.9 ms | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | interpreter | 216.8 | 363% | 3.4% | 8.0 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | yjit | 1257.0 | 2105% | 5.8% | 1.3 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | zjit | 1446.4 | 2422% | 0.2% | 1.3 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | spinel | 721.7 | 1208% | 7.9% | 2.3 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | spinel with types | 1293.5 | 2166% | 7.1% | 2.2 ms | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | spinel with types and wrapping integers | 1208.2 | 2023% | 1.7% | 2.3 ms | `1c17e6bf655d` | `b0ba049725d6` |
| king-of-fighters-95 | interpreter | 87.2 | 146% | 5.7% | 14.7 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | yjit | 616.9 | 1033% | 9.9% | 2.2 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit | 685.0 | 1147% | 5.8% | 2.1 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | spinel | 341.1 | 571% | 2.3% | 3.4 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | spinel with types | 594.5 | 995% | 2.5% | 2.5 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | spinel with types and wrapping integers | 584.7 | 979% | 8.2% | 2.5 ms | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | interpreter | 90.1 | 151% | 6.5% | 14.1 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | yjit | 601.7 | 1007% | 7.6% | 2.1 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit | 690.2 | 1156% | 6.3% | 1.9 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | spinel | 342.0 | 573% | 18.9% | 3.3 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | spinel with types | 621.3 | 1040% | 2.1% | 2.2 ms | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | spinel with types and wrapping integers | 607.1 | 1016% | 3.8% | 2.3 ms | `3dee93e9b51e` | `2deab8306c8b` |
| pokemon-crystal | interpreter | 82.8 | 139% | 3.7% | 15.3 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | yjit | 510.5 | 855% | 10.6% | 2.5 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | zjit | 568.3 | 951% | 5.0% | 2.4 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | spinel | 383.1 | 641% | 2.4% | 3.4 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | spinel with types | 488.2 | 817% | 5.1% | 2.9 ms | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | spinel with types and wrapping integers | 498.4 | 834% | 5.1% | 2.8 ms | `b4be5661bd06` | `8c6c30d50a58` |
| cpu-instructions | interpreter | 81.0 | 136% | 2.7% | 13.9 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | yjit | 555.2 | 930% | 4.0% | 2.0 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | zjit | 541.0 | 906% | 8.8% | 1.9 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | spinel | 309.0 | 517% | 10.0% | 3.4 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | spinel with types | 502.0 | 840% | 3.5% | 2.1 ms | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | spinel with types and wrapping integers | 507.0 | 849% | 2.0% | 2.0 ms | `754cbf8d6666` | `61c029fc45da` |

### Whole frames, plan 40

ruby 4.1.0 (2026-12-25 revision 149c31e378) +PRISM [x86_64-linux]; 11th Gen Intel(R) Core(TM) i7-1185G7 @ 3.00GHz; power profile performance; load 1.53 at the start; rounds: 1

| Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Slowest frame | Gaps in the sound | Pictures | Sound |
|---|---|---:|---:|---:|---:|---:|---:|---|---|
| fairylake | interpreter | 252.0 | 422% | 0.0% | 4.9 ms | 59.7 ms | 1 | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | yjit | 1561.4 | 2614% | 0.0% | 0.9 ms | 87.9 ms | 1 | `2527e2dfd41b` | `998eb2507be0` |
| fairylake | zjit | 2135.7 | 3576% | 0.0% | 0.6 ms | 24.8 ms | 0 | `2527e2dfd41b` | `998eb2507be0` |
| pokemon-red | interpreter | 189.2 | 317% | 0.0% | 10.5 ms | 21.8 ms | 0 | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | yjit | 1269.0 | 2125% | 0.0% | 1.3 ms | 50.2 ms | 1 | `1c17e6bf655d` | `b0ba049725d6` |
| pokemon-red | zjit | 1282.5 | 2147% | 0.0% | 1.6 ms | 19.1 ms | 0 | `1c17e6bf655d` | `b0ba049725d6` |
| king-of-fighters-95 | interpreter | 77.4 | 130% | 0.0% | 20.8 ms | 33.5 ms | 71 | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | yjit | 584.2 | 978% | 0.0% | 2.8 ms | 47.4 ms | 1 | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-95 | zjit | 575.3 | 963% | 0.0% | 3.9 ms | 32.2 ms | 0 | `cf5300cd1efe` | `62caab29a9b4` |
| king-of-fighters-96 | interpreter | 78.3 | 131% | 0.0% | 21.5 ms | 37.1 ms | 97 | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | yjit | 446.1 | 747% | 0.0% | 4.4 ms | 48.7 ms | 1 | `3dee93e9b51e` | `2deab8306c8b` |
| king-of-fighters-96 | zjit | 681.2 | 1141% | 0.0% | 2.5 ms | 29.6 ms | 0 | `3dee93e9b51e` | `2deab8306c8b` |
| pokemon-crystal | interpreter | 71.6 | 120% | 0.0% | 29.9 ms | 46.5 ms | 248 | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | yjit | 470.3 | 787% | 0.0% | 4.2 ms | 82.5 ms | 2 | `b4be5661bd06` | `8c6c30d50a58` |
| pokemon-crystal | zjit | 571.4 | 957% | 0.0% | 2.6 ms | 28.5 ms | 0 | `b4be5661bd06` | `8c6c30d50a58` |
| cpu-instructions | interpreter | 62.1 | 104% | 0.0% | 26.9 ms | 34.0 ms | 112 | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | yjit | 486.3 | 814% | 0.0% | 2.3 ms | 32.6 ms | 0 | `754cbf8d6666` | `61c029fc45da` |
| cpu-instructions | zjit | 528.9 | 886% | 0.0% | 3.7 ms | 25.2 ms | 1 | `754cbf8d6666` | `61c029fc45da` |
