# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The instructions that choose where the program goes on. The order of the accesses is that of
      # https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.7. One with a condition reads its operand even when the condition is
      # false, and none of them changes a flag.
      module ControlFlow
        private

        def jump(address)
          @bus.idle
          @program_counter = address
        end

        def jump_if(condition)
          address = fetch_word
          jump(address) if condition
        end

        # The offset has a sign, and counts from the instruction after this one.
        def jump_relative(offset)
          signed_offset = (offset ^ Bits::SIGN_BIT) - Bits::SIGN_BIT # glossary: signed-byte
          jump((@program_counter + signed_offset) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def jump_relative_if(condition)
          offset = fetch_byte
          jump_relative(offset) if condition
        end

        # Leaves on the stack the address of the instruction after this one, the high byte first. A restart, RST, is a
        # call whose address is part of the opcode.
        def call(address)
          push(@program_counter >> 8, @program_counter & Bits::BYTE_MASK) # glossary: high-byte, low-byte
          @program_counter = address
        end

        def call_if(condition)
          address = fetch_word
          call(address) if condition
        end

        def return_from_call = jump(pop_word)

        # RETI, the end of the routine of an interrupt. Unlike EI, it has effect at once.
        def return_from_interrupt
          return_from_call
          @interrupts_enabled = true
        end

        # Looking at the condition takes a machine cycle, which the other instructions spend reading their operand.
        def return_if(condition)
          @bus.idle
          return_from_call if condition
        end
      end
    end
  end
end
