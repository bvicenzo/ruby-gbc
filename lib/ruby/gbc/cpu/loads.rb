# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The loads that take more than one line of the table: those of register pairs, of the stack, and through an address
      # in a pair. The order of the accesses is that of https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.2 and 7.3.
      module Loads
        # LDH reaches the page of the I/O registers and high RAM with an operand of one byte
        # (https://rgbds.gbdev.io/docs/gbz80.7).
        HIGH_PAGE_START = 0xFF00

        private

        def address_in_bc
          (@register_b << 8) | @register_c # glossary: combine-bytes
        end

        def address_in_de
          (@register_d << 8) | @register_e # glossary: combine-bytes
        end

        def address_in_hl
          (@register_h << 8) | @register_l # glossary: combine-bytes
        end

        def address_in_high_page(offset) = HIGH_PAGE_START + offset

        def address_in_hl_then_increment
          address = address_in_hl
          load_hl((address + 1) & Bits::WORD_MASK) # glossary: wrap-to-word

          address
        end

        def address_in_hl_then_decrement
          address = address_in_hl
          load_hl((address - 1) & Bits::WORD_MASK) # glossary: wrap-to-word

          address
        end

        def load_bc(word)
          @register_b = word >> 8 # glossary: high-byte
          @register_c = word & Bits::BYTE_MASK # glossary: low-byte
        end

        def load_de(word)
          @register_d = word >> 8 # glossary: high-byte
          @register_e = word & Bits::BYTE_MASK # glossary: low-byte
        end

        def load_hl(word)
          @register_h = word >> 8 # glossary: high-byte
          @register_l = word & Bits::BYTE_MASK # glossary: low-byte
        end

        def load_af(word)
          @accumulator = word >> 8 # glossary: high-byte
          @flags.restore(word & Bits::BYTE_MASK) # glossary: low-byte
        end

        def load_stack_pointer_from_hl
          @bus.idle
          @stack_pointer = address_in_hl
        end

        def load_hl_from_adjusted_stack_pointer
          offset = fetch_byte
          @bus.idle
          load_hl(adjusted_stack_pointer(offset))
        end

        # The stack pointer plus a byte with a sign, for an instruction to put in a register, and the flags of that sum.
        # The half-carry and the carry are those of the low byte plus the operand, as if neither had a sign. The zero flag
        # goes off even when the result is zero.
        def adjusted_stack_pointer(offset)
          low_sum = (@stack_pointer & Bits::BYTE_MASK) + offset # glossary: low-byte
          @flags.zero = false
          @flags.subtraction = false
          @flags.half_carry = ((@stack_pointer ^ offset ^ low_sum) & Bits::HALF_CARRY_BIT) != 0 # glossary: half-carry
          @flags.carry = low_sum > Bits::BYTE_MASK
          signed_offset = (offset ^ Bits::SIGN_BIT) - Bits::SIGN_BIT # glossary: signed-byte

          (@stack_pointer + signed_offset) & Bits::WORD_MASK # glossary: wrap-to-word
        end

        # The low byte goes first. The timing figure of gb-ctr says the opposite of its own pseudocode; the sm83 cases
        # agree with the pseudocode (plans/03-cpu-registers-and-loads.md, Context).
        def store_stack_pointer(address)
          @bus.write(address, @stack_pointer & Bits::BYTE_MASK) # glossary: low-byte
          @bus.write((address + 1) & Bits::WORD_MASK, @stack_pointer >> 8) # glossary: wrap-to-word, high-byte
        end

        # The stack grows towards the lower addresses.
        def push(high, low)
          @bus.idle
          @stack_pointer = (@stack_pointer - 1) & Bits::WORD_MASK # glossary: wrap-to-word
          @bus.write(@stack_pointer, high)
          @stack_pointer = (@stack_pointer - 1) & Bits::WORD_MASK # glossary: wrap-to-word
          @bus.write(@stack_pointer, low)
        end

        def pop_word
          low = @bus.read(@stack_pointer)
          @stack_pointer = (@stack_pointer + 1) & Bits::WORD_MASK # glossary: wrap-to-word
          high = @bus.read(@stack_pointer)
          @stack_pointer = (@stack_pointer + 1) & Bits::WORD_MASK # glossary: wrap-to-word

          (high << 8) | low # glossary: combine-bytes
        end
      end
    end
  end
end
