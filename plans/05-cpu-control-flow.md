# 05 — CPU: control flow

**Status:** pending
**Depends on:** [04](04-cpu-arithmetic-and-bits.md)
**Loop:** plan loop, correctness loop

## Goal

Jumps, calls, returns, restarts, `DI`, `EI`, `HALT` and `STOP` as instructions, completing the opcode table.

## In plain words

Instructions that change where the CPU goes next: repeat a loop, call a routine and come back, skip ahead if something
was zero. With these the CPU can run real programs.

## Context

- A taken branch takes longer than one not taken ([gb-opcodes](https://gbdev.io/gb-opcodes/optables/) gives both).
- `EI` takes effect after the instruction that follows it ([Interrupts](https://gbdev.io/pandocs/Interrupts.html)).
- `STOP` is unusual: on the DMG no licensed game uses it, and on the CGB it switches the speed
  ([Using the STOP Instruction](https://gbdev.io/pandocs/Reducing_Power_Consumption.html)).

## Scope

In: the instructions, the delay of `EI`, and the tracer.
Out: taking interrupts and waking from `HALT` (plan 06), the speed switch (plan 28).

## Design notes

- Conditional instructions read their operand whether or not they branch.
- `CALL` and `RST` push the high byte first; the machine cycle of each write comes from
  [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.7.
- `HALT` sets a state that plan 06 gives meaning to. `STOP` outside a speed switch is recorded as a gap and warns.
- The sm83 cases also have `ime`, and `ei` after `EI`. The runner of plan 03 does not compare them; this plan makes it do
  so.
- With the table complete, `Cpu::UnimplementedOpcode` (plan 03) goes away.
- `Debug::Tracer` prints the state before each instruction in Gameboy Doctor's format
  ([Gameboy Doctor](https://github.com/robert/gameboy-doctor)). It is not a hot path.

## Tasks

- [ ] `JR`, `JP`, `CALL`, `RET`, `RETI`, `RST`, with and without conditions
- [ ] `DI`, `EI` and its delay, `HALT`, `STOP`
- [ ] `Debug::Tracer`

## Acceptance criteria

- [ ] All 500 files of the sm83 cases pass in the slow suite, and the sample of each in the fast one.
- [ ] A tiny program written in the spec runs a loop with a call and a return.
- [ ] The tracer's first line for a test ROM is the reference log's first line.

## Open decisions

1. What `HALT` and `STOP` do in the sm83 cases, which record three cycles for `HALT`. Recommendation: check the cases
   when the plan starts, and exclude a file only with a recorded reason and the user's agreement.

## References

[CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html),
[Interrupts](https://gbdev.io/pandocs/Interrupts.html),
[STOP](https://gbdev.io/pandocs/Reducing_Power_Consumption.html), [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf)
7.7 and 7.8, [Gameboy Doctor](https://github.com/robert/gameboy-doctor)

## Manual test

1. Run the CPU specs with `SLOW=1`. Expected: all 500 files green.
2. Run `bundle exec rake 'cpu:trace[<rom>,5]'`. Expected: five lines such as
   `A:01 F:B0 B:00 C:13 ... PC:0100 PCMEM:00,C3,13,02`.

## Jargon

- **Stack**: a pile in memory where a call leaves the address to come back to.
- **Trace**: a log with the CPU's state before every instruction.
