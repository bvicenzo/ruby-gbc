# 05 — CPU: control flow

**Status:** in progress (base fe530a1)
**Depends on:** [04](04-cpu-arithmetic-and-bits.md)
**Loop:** plan loop, correctness loop

## Goal

Jumps, calls, returns, restarts, `DI`, `EI`, `HALT` and `STOP` as instructions, completing the opcode table.

## In plain words

Instructions that change where the CPU goes next: repeat a loop, call a routine and come back, skip ahead if something
was zero. With these the CPU can run real programs.

## Context

- A taken branch takes longer than one not taken ([gb-opcodes](https://gbdev.io/gb-opcodes/optables/) gives both).
- `EI` takes effect after the instruction that follows it, so `EI` and then `DI` lets no interrupt through
  ([Interrupts](https://gbdev.io/pandocs/Interrupts.html)). `RETI` takes effect at once.
- `STOP` is unusual: no licensed game uses it but to switch the speed of the CGB
  ([Using the STOP Instruction](https://gbdev.io/pandocs/Reducing_Power_Consumption.html)).
- The registers after the DMG's boot ROM are documented
  ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)), and two of the flags depend on the header
  checksum of the cartridge (decision 4).

## Scope

In: the 34 instructions that are left, the delay of `EI`, the registers after the DMG's boot ROM, and the tracer.
Out: taking interrupts and waking from `HALT` (plan 06), the button that wakes from `STOP` (plan 15), the speed switch
(plan 28).

## Design notes

- `Cpu::ControlFlow` has the jumps, the calls and the returns. Conditional instructions read their operand whether or
  not they branch.
- `CALL` and `RST` push the high byte first; the machine cycle of each write comes from
  [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.7.
- `EI` leaves a note, and the next `step` turns IME on before it runs its instruction, so a `DI` there still wins. Plan
  06 asks about interrupts before that point.
- A CPU that is locked up, halted or stopped lets one machine cycle pass at each `step`. One boolean covers the three on
  the hot path, `running?`; `locked?`, `halted?` and `stopped?` tell which one it is. The core prints nothing, so `STOP`
  does not warn: whoever runs the CPU asks.
- The sm83 cases also have `ime`, and `ei` after `EI`. The runner of plan 03 does not compare them, and this plan makes
  it do so. They also have `ie`, but only before the instruction, so there is nothing to compare it with.
- With the table complete, `Cpu::UnimplementedOpcode` (plan 03) goes away.
- `Debug::Tracer` gives the state before each instruction in Gameboy Doctor's format
  ([Gameboy Doctor](https://github.com/robert/gameboy-doctor)). It is not a hot path.
- The tracer reads the four bytes at the program counter with `Bus#peek`, which takes no time, or tracing a program
  would change its timing.
- `rake cpu:trace` takes the ROM from a variable, as `rom:header` does, because rake splits what is in brackets at the
  commas, and some of Blargg's ROMs have them in their names. How many lines to print is `COUNT`, because `LINES` is
  where a shell keeps the height of the terminal.

## Decisions

Settled with the user on 2026-12-24.

1. **`STOP` has 2 bytes, and the second is read and ignored.** The sources disagree. Pan Docs, gb-opcodes and SameBoy
   say 2, while the sm83 case file `10.json` moves the program counter by 1. The documentation is the truth, and the
   cases were translated from another emulator, so **`10.json` is not run**. No test ROM that we found decides it for
   the DMG. Pan Docs also has the exception, 1 byte when an interrupt is pending, which plan 06 adds.
   They disagree on its time too: gb-opcodes gives 4 clocks, 1 machine cycle, to the whole instruction, and SameBoy
   spends another to read the second byte, with a note that nobody verified it. We follow SameBoy.
2. **The sm83 cases of `HALT` have 3 machine cycles: the instruction takes 1, and the CPU rests for the other 2.** The
   runner lets a halted CPU rest until the cycles of the case have passed. It looks at the state of the CPU, not at the
   opcode.
3. **The registers after the DMG's boot ROM come forward from plan 06**, because the tracer starts from them.
   `Dmg.registers_after_boot(header)` gives them, and the header says its checksum.
4. **After boot, H is on when the low 4 bits of the checksum are not 0, and C when the checksum is not `$00`.** Pan Docs
   says that both are off when the checksum is `$00`, and both on otherwise. The
   [disassembly of the boot ROM](https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM) says more: the flags are what
   is left of its last sum, at `$00F9`, which adds the checksum and gives `$00`. We follow the program itself. No test
   ROM that we found decides it, and Pokémon Red, whose checksum is `$20`, is one of the few where they differ.

## Tasks

- [x] `JR` and `JP`, with and without conditions
- [x] `CALL`, `RET` and `RST`, with and without conditions
- [x] `DI`, `EI` and its delay, `RETI`; `ime` and `ei` in the sm83 runner
- [x] `HALT` and `STOP`; the end of `Cpu::UnimplementedOpcode`
- [x] `Dmg.registers_after_boot`
- [x] `Bus#peek`
- [x] `Debug::Tracer`
- [x] `rake cpu:trace`

## Acceptance criteria

- [x] 499 of the 500 files of the sm83 cases pass in the slow suite, and the sample of each in the fast one, `ime` and
  `ei` included. The other is `10.json` (decision 1).
- [x] `STOP` has examples of its own, with their source.
- [x] A tiny program written in the spec runs a loop with a call and a return.
- [x] The tracer's first lines for one of Blargg's ROMs are the first lines of its reference log.
- [x] No instruction of this plan allocates, on the real bus.
- [x] `Cpu::UnimplementedOpcode` is gone.
- [x] Branch coverage of the new files is complete.

## What was done

- The 34 instructions that were left. `Cpu::ControlFlow` has the jumps, the calls and the returns, and `Cpu` itself the
  states: interrupts enabled or about to be, halted, stopped and locked up. `Cpu::UnimplementedOpcode` is gone.
- `Sm83Cases` compares `ime` and `ei` in every case, and lets a halted CPU rest for the cycles that are left.
- `Dmg.registers_after_boot`, `Cartridge::Header#checksum`, `Bus#peek` and `Debug::Tracer`.
- `rake cpu:trace`, which `CpuTraceReport` prints. `RequestedRom`, in `rakelib/`, which the plan did not have, opens the
  ROM for it and for `rom:header`.
- `TestRoms::ZipArchive#lines_of`, which the plan did not have, reads a reference log line by line. Plan 06 can use it.
- The tracer agrees with the first 1000 lines of the log of `06-ld r,r.gb`, in the slow suite. A comparison by hand, up
  to 400 000 lines of each of the 11 logs, found one difference, in `02-interrupts.gb`, where the first interrupt has to
  be taken.
- That ROM declares MBC1, which we do not have yet, so the spec of the tracer reads it as a cartridge with no mapper. It
  has 32 KiB, and those lines change no bank.

## References

[CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html),
[Interrupts](https://gbdev.io/pandocs/Interrupts.html), [halt](https://gbdev.io/pandocs/halt.html),
[STOP](https://gbdev.io/pandocs/Reducing_Power_Consumption.html),
[Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html),
[gb-opcodes](https://gbdev.io/gb-opcodes/optables/), [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) 7.7 and 7.8,
[SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c),
[SingleStepTests/sm83](https://github.com/SingleStepTests/sm83),
[Gameboy Doctor](https://github.com/robert/gameboy-doctor)

## Manual test

1. Run `SLOW=1 RUBYOPT=--yjit bundle exec rspec spec/ruby/gbc/cpu_control_flow_spec.rb`. Expected: every opcode of this
   plan listed by its name, and green.
2. Run `bundle exec rake cpu:trace ROM='spec/fixtures/test_roms/mooneye-test-suite/acceptance/jp_timing.gb' COUNT=5`.
   Expected: five lines, the first of them starting with
   `A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:`.

Blargg's ROMs declare a mapper that we only have from plan 08, so `cpu:trace` refuses them until then.

## Jargon

- **Stack**: a pile in memory where a call leaves the address to come back to.
- **Trace**: a log with the CPU's state before every instruction. `PCMEM` is the four bytes from the program counter on.
- **IME**: the CPU's own switch for interrupts. `EI` turns it on and `DI` off.
- **Relative jump**: a jump that says how far to go, ahead or back, and not where to.
