# Benchmarks

How fast the emulator is, and what each attempt to make it faster gave, the discarded ones too. A result is only worth
what its conditions say, so each table has them. For what ruby-nes had already found, see
[inherited findings](inherited-findings.md).

## How to read a table

- **Million machine cycles a second**: how much of the console's time was emulated in a second of ours. A machine cycle
  is the time of one access to memory. The console makes 1.048576 million of them a second
  ([Rendering](https://gbdev.io/pandocs/Rendering.html)).
- **Real time**: the same number as a share of the console's speed. At 100% the emulator is exactly as fast as it.
- **Spread**: how far the slowest run is from the fastest. A change smaller than it says little.
- **Change** and **By round**: how much faster than the baseline a variant was, in the median and in each round. A
  variant is the same code written another way ([plan 09](../plans/09-cpu-benchmark.md)).
- **Configuration**: Ruby with no JIT (`interpreter`), or with one of its two JITs, the compilers that turn code into
  machine code while it runs. `at start` means that the JIT was on from the first instruction; see below.

This is the CPU, the bus, the cartridge, the timer and the serial port, with no picture and no sound. A whole game will
be much slower.

## Summary

Plan 09, on 2026-12-24, the CPU alone:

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

So the program runs interpreted for a while and then calls `RubyVM::YJIT.enable`. Ten frames, about 50 ms, were enough
for the CPU alone; one was not. Things tried that did not help: other values of `--yjit-call-threshold`,
`--yjit-cold-threshold` and `--yjit-mem-size`.

**What is not known:** which rule inside YJIT does it. We saw the effect, and did not confirm the cause in its source.
ZJIT also gains by starting late, 5.1 to 9.2, but the ten lines above run the same in it both ways, so its reason is
another one, and we did not look for it.

### The devices called by deadline

After each instruction the console asked the timer and the serial port to catch up with the clock. Now the interrupt
controller keeps the dot of the nearest thing that any of them has to do, and the console compares one number. Measured
under YJIT, in turns with the commit before (`7d46d66`), 3 runs a round; millions of machine cycles a second:

| Round | 1 | 2 | 3 | 4 | 5 |
|---|---:|---:|---:|---:|---:|
| Before | 29.2 | 27.8 | 27.9 | 27.7 | 27.9 |
| After | 33.1 | 31.5 | 31.6 | 31.5 | 32.0 |
| Change | +14% | +13% | +13% | +14% | +15% |

### Verdicts on the variants

Against the code with that change already in. "Kept" needs 3% under YJIT; what also makes the code harder to read, or
changes the architecture, is the user's to decide.

| Variant | YJIT | ZJIT | No JIT | Verdict |
|---|---:|---:|---:|---|
| `bits_helpers`: helpers with names for bytes and words | -7% | -9% | -8% | discarded: the inline operators stay on hot paths |
| `clock_in_cpu`: the clock in the CPU, not in the bus | +2%, noisy | +4% | 0% | discarded: the exact clock costs the same in either place |
| `prefixed_by_fields`: `$CB` decoded by fields | 0% | 0% | 0% | discarded; few instructions of this workload are of that table |
| `register_pairs`: BC, DE and HL as 16 bits | +3% | -3% | -2% | recommended against: at the limit, and worse in the others |
| `rare_states_in_one_flag`: one question in the place of three | +3% to +4% | +2% | +1% | recommended against: one more state to keep right, for a gain at the limit |
| `window_distances`: tables that hold distances, not starts | +5% to +7% | +2% | 0% | open: a small loss of clarity |
| `flat_work_ram`: work RAM with no table of windows | +10% to +11% | +4% | +8% | open: only the first model can have it, so the two would have a bus each |

The last two are two ways of making the same read cheaper. Recommendation: decide in plan 24, with whole frames
measured, because at 30 times real time the CPU is not what holds the emulator back.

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
