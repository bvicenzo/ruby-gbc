# frozen_string_literal: true

module TestRoms
  # The result that Mooneye's ROMs leave in six registers when they reach the instruction LD B, B, which does nothing
  # else (https://github.com/Gekkio/mooneye-test-suite, "Pass/fail reporting"). A ROM of another suite may use the same
  # instruction for itself, so any other value means nothing.
  class RegisterValues
    LOAD_B_FROM_B = 0x40
    # How the older version of the suite ends (https://github.com/wilbertpol/mooneye-gb).
    UNDEFINED_OPCODE = 0xED
    LAST_OPCODES = [LOAD_B_FROM_B, UNDEFINED_OPCODE].freeze
    REGISTERS = %i[register_b register_c register_d register_e register_h register_l].freeze
    # Their values, in the same order.
    SUCCESS = [3, 5, 8, 13, 21, 34].freeze
    FAILURE = ([0x42] * 6).freeze

    def initialize(console)
      @console = console
    end

    def result
      return unless LAST_OPCODES.include?(@console.bus.peek(@console.cpu.program_counter))

      case @console.cpu.registers.to_h.values_at(*REGISTERS)
      when SUCCESS then RomResult.new(outcome: :passed, details: 'the registers have the values of a success')
      when FAILURE then RomResult.new(outcome: :failed, details: 'the registers have the values of a failure')
      end
    end
  end
end
