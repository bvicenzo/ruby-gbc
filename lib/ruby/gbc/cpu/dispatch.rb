# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # Which instruction each opcode is, laid out as the opcode table (https://gbdev.io/gb-opcodes/optables/): one
      # `case` for the rows, by the high 4 bits of the opcode, and one for the columns of each row. Two levels run faster
      # than one of 256 (docs/architecture.md, decision 5).
      module Dispatch
        private

        # The whole table is one method on purpose: Ruby jumps straight to the branch of a literal, and the table can be
        # compared with the published one line by line.
        # rubocop:disable-next Metrics/CyclomaticComplexity, Metrics/MethodLength
        def execute(opcode)
          case opcode >> Bits::NIBBLE_WIDTH # glossary: high-nibble
          when 0x0
            case opcode
            when 0x00 then nil # NOP
            else refuse(opcode)
            end
          when 0xD
            case opcode
            when 0xD3, 0xDB, 0xDD then lock_up(opcode)
            else refuse(opcode)
            end
          when 0xE
            case opcode
            when 0xE3, 0xE4, 0xEB, 0xEC, 0xED then lock_up(opcode)
            else refuse(opcode)
            end
          when 0xF
            case opcode
            when 0xF4, 0xFC, 0xFD then lock_up(opcode)
            else refuse(opcode)
            end
          else refuse(opcode)
          end
        end
      end
    end
  end
end
