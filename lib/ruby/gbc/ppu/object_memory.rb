# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Object memory, OAM, at $FE00-$FE9F, as the CPU sees it: while the PPU looks for the objects of a line and draws
      # it, the CPU cannot reach it (https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html). It also answers for the area
      # after it, $FEA0-$FEFF, which holds nothing and is locked with it
      # (https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range).
      class ObjectMemory
        START = 0xFE00
        SIZE = 160
        AREA_AFTER_START = START + SIZE

        # What a read gives while the PPU has the memory.
        LOCKED = 0xFF
        # What the area after it gives at other times, on the first model.
        NOTHING_THERE = 0x00

        # `clock` answers `elapsed_dots`, and `timing` says when the PPU has the memory. It starts with zeros, so that
        # runs are reproducible. On the hardware it is random (https://gbdev.io/pandocs/Power_Up_Sequence.html).
        def initialize(clock:, timing:)
          @clock = clock
          @timing = timing
          @bytes = Array.new(SIZE, 0)
        end

        def read(address)
          return LOCKED unless @timing.object_memory_readable?(@clock.elapsed_dots)

          address < AREA_AFTER_START ? @bytes[address - START] : NOTHING_THERE
        end

        def write(address, value)
          return if address >= AREA_AFTER_START

          @bytes[address - START] = value if @timing.object_memory_writable?(@clock.elapsed_dots)
        end
      end
    end
  end
end
