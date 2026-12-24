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
- The registers after the DMG's boot ROM are documented, and two of its flags depend on the cartridge: H and C are off
  when the header checksum is `$00`, and on otherwise
  ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)).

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
  the hot path; `locked?`, `halted?` and `stopped?` tell which one it is. The core prints nothing, so `STOP` does not
  warn: whoever runs the CPU asks.
- The sm83 cases also have `ime`, and `ei` after `EI`. The runner of plan 03 does not compare them, and this plan makes
  it do so. They also have `ie`, but only before the instruction, so there is nothing to compare it with.
- With the table complete, `Cpu::UnimplementedOpcode` (plan 03) goes away.
- `Debug::Tracer` gives the state before each instruction in Gameboy Doctor's format
  ([Gameboy Doctor](https://github.com/robert/gameboy-doctor)). It is not a hot path.
- The tracer reads the four bytes at the program counter with `Bus#peek`, which takes no time, or tracing a program
  would change its timing.
- `rake cpu:trace` takes the ROM from a variable, as `rom:header` does, because rake splits what is in brackets at the
  commas, and some of Blargg's ROMs have them in their names.

## Decisions

Settled with the user on 2026-12-24.

1. **`STOP` has 2 bytes, and the second is read and ignored.** The sources disagree. Pan Docs, gb-opcodes and SameBoy
   say 2, while the sm83 case file `10.json` moves the program counter by 1. The documentation is the truth, and the
   cases were translated from another emulator, so **`10.json` is not run**. No test ROM that we found decides it for
   the DMG. Pan Docs also has the exception, 1 byte when an interrupt is pending, which plan 06 adds.
2. **The sm83 cases of `HALT` have 3 machine cycles: the instruction takes 1, and the CPU rests for the other 2.** The
   runner lets a halted CPU rest until the cycles of the case have passed. It looks at the state of the CPU, not at the
   opcode.
3. **The registers after the DMG's boot ROM come forward from plan 06**, because the tracer starts from them.
   `Dmg.registers_after_boot(header)` gives them, and the header says its checksum.

## Tasks

- [ ] `JR` and `JP`, with and without conditions
- [ ] `CALL`, `RET` and `RST`, with and without conditions
- [ ] `DI`, `EI` and its delay, `RETI`; `ime` and `ei` in the sm83 runner
- [ ] `HALT` and `STOP`; the end of `Cpu::UnimplementedOpcode`
- [ ] `Dmg.registers_after_boot`
- [ ] `Bus#peek`
- [ ] `Debug::Tracer`
- [ ] `rake cpu:trace`

## Acceptance criteria

- [ ] 499 of the 500 files of the sm83 cases pass in the slow suite, and the sample of each in the fast one, `ime` and
  `ei` included. The other is `10.json` (decision 1).
- [ ] `STOP` has examples of its own, with their source.
- [ ] A tiny program written in the spec runs a loop with a call and a return.
- [ ] The tracer's first lines for one of Blargg's ROMs are the first lines of its reference log.
- [ ] No instruction of this plan allocates, on the real bus.
- [ ] `Cpu::UnimplementedOpcode` is gone.
- [ ] Branch coverage of the new files is complete.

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
2. Run `bundle exec rake cpu:trace ROM='spec/fixtures/test_roms/mooneye-test-suite/acceptance/jp_timing.gb' LINES=5`.
   Expected: five lines, the first of them starting with
   `A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:`.

Blargg's ROMs declare a mapper that we only have from plan 08, so `cpu:trace` refuses them until then.

## Jargon

- **Stack**: a pile in memory where a call leaves the address to come back to.
- **Trace**: a log with the CPU's state before every instruction.
- **IME**: the CPU's own switch for interrupts. `EI` turns it on and `DI` off.
- **Relative jump**: a jump that says how far to go, ahead or back, and not where to.
