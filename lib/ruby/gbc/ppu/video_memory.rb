# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Video RAM, at $8000-$9FFF, as the CPU sees it: while the PPU draws a line, it cannot reach it
      # (https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html).
      class VideoMemory
        START = 0x8000
        SIZE = 8 * KIBIBYTE

        # What a read gives while the PPU has the memory.
        LOCKED = 0xFF

        # `clock` answers `elapsed_dots`, and `timing` says when the PPU has the memory. It starts with zeros, which is
        # what the boot ROM leaves in most of it (https://gbdev.io/pandocs/Power_Up_Sequence.html).
        def initialize(clock:, timing:)
          @clock = clock
          @timing = timing
          @bytes = Array.new(SIZE, 0)
        end

        def read(address)
          @timing.video_memory_readable?(@clock.elapsed_dots) ? @bytes[address - START] : LOCKED
        end

        def write(address, value)
          @bytes[address - START] = value if @timing.video_memory_writable?(@clock.elapsed_dots)
        end
      end
    end
  end
end
