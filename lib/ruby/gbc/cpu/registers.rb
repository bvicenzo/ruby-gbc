# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      Registers = Data.define(
        :accumulator,
        :flags,
        :register_b,
        :register_c,
        :register_d,
        :register_e,
        :register_h,
        :register_l,
        :stack_pointer,
        :program_counter
      )

      # The values of the registers at one moment, to start a CPU from or to look at one between instructions
      # (https://gbdev.io/pandocs/CPU_Registers_and_Flags.html). The stack pointer and the program counter have 16 bits,
      # and the others 8. `flags` is the register F, as a byte.
      class Registers
        ZEROS = Registers.members.to_h { |name| [name, 0] }.freeze

        # The registers that are not given are zero.
        def initialize(**values) = super(**ZEROS, **values)
      end
    end
  end
end
