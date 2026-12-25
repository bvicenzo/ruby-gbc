# frozen_string_literal: true

module Ruby
  module Gbc
    module Debug
      # Tells the state of the CPU before an instruction, in the format of the logs of Gameboy Doctor
      # (https://github.com/robert/gameboy-doctor), so that a run can be compared with theirs. It creates objects, so it
      # is not for hot paths.
      class Tracer
        REGISTERS_FORMAT = 'A:%<accumulator>02X F:%<flags>02X B:%<register_b>02X C:%<register_c>02X ' \
                           'D:%<register_d>02X E:%<register_e>02X H:%<register_h>02X L:%<register_l>02X ' \
                           'SP:%<stack_pointer>04X PC:%<program_counter>04X'
        # The longest instruction has 3 bytes; the format shows one more.
        SHOWN_BYTES = 4

        def initialize(cpu:, bus:)
          @cpu = cpu
          @bus = bus
        end

        # The registers, and the bytes of the next instruction. When the CPU read its opcode ahead, the program counter
        # shown is where that opcode is. Taking the line changes nothing in the console.
        def line
          registers = @cpu.registers.with(program_counter: @cpu.next_instruction)

          "#{format(REGISTERS_FORMAT, registers.to_h)} PCMEM:#{bytes_at(registers.program_counter)}"
        end

        private

        def bytes_at(address)
          Array
            .new(SHOWN_BYTES) { |offset| format('%02X', @bus.peek(Bits.wrap_to_word(address + offset))) }
            .join(',')
        end
      end
    end
  end
end
