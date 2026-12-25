# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The registers that Nintendo never told programmers about, and which do nothing that anybody knows
      # (https://gbdev.io/pandocs/CGB_Registers.html#undocumented-registers). With them are PCM12 and PCM34, the levels
      # of the channels of the sound, which stay at 0 until plan 31
      # (https://gbdev.io/pandocs/Audio_details.html#audio-digital-outputs-cgb-only).
      module UndocumentedRegisters
        BYTES = [0xFF72, 0xFF73].freeze
        # It exists only in CGB Mode.
        BYTE_OF_CGB_MODE = 0xFF74
        THREE_BITS = 0xFF75
        WRITABLE_OF_THREE_BITS = 0b0111_0000
        SOUND_LEVELS = [0xFF76, 0xFF77].freeze

        def self.in_non_cgb_mode
          {
            **BYTES.to_h { |address| [address, byte] },
            THREE_BITS => Register.new(writable: WRITABLE_OF_THREE_BITS),
            **SOUND_LEVELS.to_h { |address| [address, Register.new(writable: 0, unused: 0)] }
          }
        end

        def self.in_cgb_mode = { **in_non_cgb_mode, BYTE_OF_CGB_MODE => byte }

        def self.byte = Register.new(writable: Bits::BYTE_MASK)
        private_class_method :byte
      end
    end
  end
end
