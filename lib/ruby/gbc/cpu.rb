# frozen_string_literal: true

require_relative 'cpu/flags'
require_relative 'cpu/registers'
require_relative 'cpu/loads'
require_relative 'cpu/arithmetic'
require_relative 'cpu/logic'
require_relative 'cpu/rotations'
require_relative 'cpu/single_bits'
require_relative 'cpu/control_flow'
require_relative 'cpu/dispatch'
require_relative 'cpu/prefixed_dispatch'

module Ruby
  module Gbc
    # The processor of the console, a Sharp SM83 (https://gbdev.io/pandocs/CPU_Registers_and_Flags.html). It runs one
    # instruction at each `step`, and reaches everything else through the bus, whose clock advances at every access.
    #
    # The hardware reads the next opcode while it finishes an instruction (https://gekkio.fi/files/gb-docs/gbctr.pdf,
    # 6.1). Here an instruction starts by reading its own opcode, which puts every access on the same machine cycle.
    class Cpu
      include Loads
      include Arithmetic
      include Logic
      include Rotations
      include SingleBits
      include ControlFlow
      include Dispatch
      include PrefixedDispatch

      # `interrupts_enabled` is the switch IME, which is off when a game starts
      # (https://gbdev.io/pandocs/Interrupts.html).
      def initialize(bus:, registers: Registers.new, interrupts_enabled: false)
        @bus = bus
        @accumulator = registers.accumulator
        @flags = Flags.new(registers.flags)
        @register_b = registers.register_b
        @register_c = registers.register_c
        @register_d = registers.register_d
        @register_e = registers.register_e
        @register_h = registers.register_h
        @register_l = registers.register_l
        @stack_pointer = registers.stack_pointer
        @program_counter = registers.program_counter
        @interrupts_enabled = interrupts_enabled
        @enabling_interrupts = false
        @running = true
        @halted = false
        @stopped = false
        @locked = false
        @locking_opcode = 0
      end

      # Runs the instruction at the program counter. A CPU that is halted, stopped or locked up only lets one machine
      # cycle pass.
      def step
        return @bus.idle unless @running

        finish_enabling_interrupts if @enabling_interrupts
        execute(fetch_byte)
      end

      # A copy of the registers. It creates an object, so it is not for hot paths.
      def registers
        Registers.new(
          accumulator: @accumulator,
          flags: @flags.to_byte,
          register_b: @register_b,
          register_c: @register_c,
          register_d: @register_d,
          register_e: @register_e,
          register_h: @register_h,
          register_l: @register_l,
          stack_pointer: @stack_pointer,
          program_counter: @program_counter
        )
      end

      # Whether the CPU takes interrupts at all. The documentation calls it IME, and no program can read it.
      def interrupts_enabled? = @interrupts_enabled

      # Whether the last instruction was EI, whose effect waits for one more instruction.
      def enabling_interrupts? = @enabling_interrupts

      # Whether the next step runs an instruction. A CPU that does not is halted, stopped or locked up.
      def running? = @running

      # Whether HALT put the CPU to rest until an interrupt (https://gbdev.io/pandocs/halt.html).
      def halted? = @halted

      # Whether STOP put the whole console to rest until a button is pressed
      # (https://gbdev.io/pandocs/Reducing_Power_Consumption.html).
      def stopped? = @stopped

      # Whether an undefined opcode stopped the CPU. On the hardware, only turning the console off gets it out of there
      # (https://gbdev.io/pandocs/CPU_Instruction_Set.html).
      def locked? = @locked

      # The undefined opcode that locked the CPU up, or nil.
      def locking_opcode = @locked ? @locking_opcode : nil

      private

      # The byte at the program counter, which then moves to the next one.
      def fetch_byte
        byte = @bus.read(@program_counter)
        @program_counter = (@program_counter + 1) & Bits::WORD_MASK # glossary: wrap-to-word

        byte
      end

      # The two bytes at the program counter, the low one first.
      def fetch_word
        low = fetch_byte
        high = fetch_byte

        (high << 8) | low # glossary: combine-bytes
      end

      # EI. The next step does the rest.
      def start_enabling_interrupts
        @enabling_interrupts = true
      end

      # Happens before the instruction after EI runs, so a DI there still has the last word.
      def finish_enabling_interrupts
        @enabling_interrupts = false
        @interrupts_enabled = true
      end

      # DI.
      def disable_interrupts
        @interrupts_enabled = false
      end

      def halt
        @running = false
        @halted = true
      end

      # The byte after STOP is part of it, and has no effect.
      def stop
        fetch_byte
        @running = false
        @stopped = true
      end

      def lock_up(opcode)
        @running = false
        @locked = true
        @locking_opcode = opcode
      end
    end
  end
end
