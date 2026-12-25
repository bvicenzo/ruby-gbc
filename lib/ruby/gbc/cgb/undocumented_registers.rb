# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The registers that Nintendo never told programmers about, and which do nothing that anybody knows
      # (https://gbdev.io/pandocs/CGB_Registers.html#undocumented-registers).
      module UndocumentedRegisters
        # The addresses of those that keep all their bits.
        WHOLE = [0xFF72, 0xFF73].freeze
        # This one too, but it exists only in CGB Mode.
        WHOLE_IN_CGB_MODE = 0xFF74
        # That of the one that keeps only 3 bits, and which.
        PARTIAL = 0xFF75
        PARTIAL_BITS = 0b0111_0000

        def self.in_non_cgb_mode
          { **WHOLE.to_h { |address| [address, whole] }, PARTIAL => Register.new(writable: PARTIAL_BITS) }
        end

        def self.in_cgb_mode = { **in_non_cgb_mode, WHOLE_IN_CGB_MODE => whole }

        def self.whole = Register.new(writable: Bits::BYTE_MASK)
        private_class_method :whole
      end
    end
  end
end
