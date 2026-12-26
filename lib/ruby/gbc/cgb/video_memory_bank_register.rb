# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # VBK, which chooses the bank of video RAM that the CPU sees
      # (https://gbdev.io/pandocs/CGB_Registers.html#ff4f--vbk-cgb-mode-only-vram-bank).
      class VideoMemoryBankRegister < Register
        def initialize(bus:, video_memory:)
          super(writable: Bits::BIT_0)
          @bus = bus
          @video_memory = video_memory
        end

        def write(_address, value)
          super
          @video_memory.select_bank(@value)
          @bus.bank_changed
        end
      end
    end
  end
end
