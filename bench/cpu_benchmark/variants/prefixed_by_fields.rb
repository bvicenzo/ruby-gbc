# frozen_string_literal: true

# The opcodes after $CB decoded by their fields, and not by a table of 256 lines: 2 bits choose the kind of operation,
# 3 the bit or the rotation, and 3 the operand (https://gbdev.io/pandocs/CPU_Instruction_Set.html, block $CB).
# The original gets another name, so that the variant fails if it is not there.
CpuBenchmark::SourceRewrite
  .load('cpu/prefixed_dispatch.rb', { 'def execute_prefixed(' => 'def execute_prefixed_by_table(' })

module Ruby
  module Gbc
    class Cpu
      module PrefixedDispatch
        BIT_MASKS = [0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80].freeze

        private

        def execute_prefixed(opcode)
          column = opcode & 7
          operand = prefixed_operand(column)
          row = (opcode >> 3) & 7

          case opcode >> 6
          when 0 then put_prefixed_result(column, moved_bits(row, operand))
          when 1 then test_bit(operand, BIT_MASKS[row])
          when 2 then put_prefixed_result(column, reset_bit(operand, BIT_MASKS[row]))
          else put_prefixed_result(column, set_bit(operand, BIT_MASKS[row]))
          end
        end

        # rubocop:disable-next Metrics/CyclomaticComplexity
        def prefixed_operand(column)
          case column
          when 0 then @register_b
          when 1 then @register_c
          when 2 then @register_d
          when 3 then @register_e
          when 4 then @register_h
          when 5 then @register_l
          when 6 then @bus.read(address_in_hl)
          else @accumulator
          end
        end

        # rubocop:disable-next Metrics/CyclomaticComplexity
        def put_prefixed_result(column, byte)
          case column
          when 0 then @register_b = byte
          when 1 then @register_c = byte
          when 2 then @register_d = byte
          when 3 then @register_e = byte
          when 4 then @register_h = byte
          when 5 then @register_l = byte
          when 6 then @bus.write(address_in_hl, byte)
          else @accumulator = byte
          end
        end

        # rubocop:disable-next Metrics/CyclomaticComplexity
        def moved_bits(row, byte)
          case row
          when 0 then rotate_left_circular(byte)
          when 1 then rotate_right_circular(byte)
          when 2 then rotate_left(byte)
          when 3 then rotate_right(byte)
          when 4 then shift_left(byte)
          when 5 then shift_right_keeping_sign(byte)
          when 6 then swap_nibbles(byte)
          else shift_right(byte)
          end
        end
      end
    end
  end
end
