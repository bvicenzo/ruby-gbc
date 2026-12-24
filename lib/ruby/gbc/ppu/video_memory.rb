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

        # `bytes` is what the memory has, which the renderer reads too. `clock` answers `elapsed_dots`, and `timing`
        # says when the PPU has the memory.
        def initialize(bytes:, clock:, timing:, renderer:)
          @bytes = bytes
          @clock = clock
          @timing = timing
          @renderer = renderer
        end

        # Puts bytes there from the start of the memory on, with no time passing and no locks: what a program that ran
        # before has left.
        def load(bytes)
          @bytes[0, bytes.size] = bytes
        end

        def read(address)
          @timing.video_memory_readable?(@clock.elapsed_dots) ? @bytes[address - START] : LOCKED
        end

        # The byte at an address, for the OAM DMA, which the lock does not stop. SameBoy does the same (read_vram,
        # https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c).
        def source_byte(address) = @bytes[address - START]

        def write(address, value)
          dot = @clock.elapsed_dots
          return unless @timing.video_memory_writable?(dot)

          @renderer.catch_up(dot)
          @bytes[address - START] = value
        end
      end
    end
  end
end
