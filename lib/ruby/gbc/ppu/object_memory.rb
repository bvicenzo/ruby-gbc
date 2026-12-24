# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Object memory, OAM, at $FE00-$FE9F, as the CPU sees it: while the PPU looks for the objects of a line and draws
      # it, the CPU cannot reach it (https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html). Neither can it while an OAM
      # DMA fills it (https://gbdev.io/pandocs/OAM_DMA_Transfer.html). It also answers for the area
      # after it, $FEA0-$FEFF, which holds nothing and is locked with it
      # (https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range).
      class ObjectMemory
        START = 0xFE00
        SIZE = 160
        AREA_AFTER_START = START + SIZE

        # What a read gives while the PPU or the DMA has the memory.
        LOCKED = 0xFF
        # What the area after it gives at other times, on the first model.
        NOTHING_THERE = 0x00

        # `bytes` is what the memory has, which the PPU reads too. `clock` answers `elapsed_dots`, and `timing` says
        # when the PPU has the memory.
        def initialize(bytes:, clock:, timing:, renderer:)
          @bytes = bytes
          @clock = clock
          @timing = timing
          @renderer = renderer
          @transfer_after = 0
          @transfer_until = 0
        end

        def read(address)
          dot = @clock.elapsed_dots
          return LOCKED if transferring?(dot) || !@timing.object_memory_readable?(dot)

          address < AREA_AFTER_START ? @bytes[address - START] : NOTHING_THERE
        end

        def write(address, value)
          return if address >= AREA_AFTER_START

          dot = @clock.elapsed_dots
          return if transferring?(dot) || !@timing.object_memory_writable?(dot)

          @renderer.catch_up_with_search(dot)
          @bytes[address - START] = value
        end

        # A DMA has the memory after one dot and until another. If one had it already, it is as if it went on.
        def start_transfer(after_dot, until_dot)
          prepare_transfer(@clock.elapsed_dots)
          @transfer_after = after_dot unless transferring?(after_dot)
          delay_transfer_end(until_dot)
        end

        # The DMA had to wait, so it ends later.
        def delay_transfer_end(until_dot)
          @transfer_until = until_dot
          @renderer.hide_objects(@transfer_after, until_dot)
        end

        # The bytes, or who may see them, are about to change after this dot, so the PPU draws first what comes before.
        def prepare_transfer(dot)
          @renderer.catch_up_with_search(dot)
        end

        # The DMA puts a byte in one of the 160 places.
        def transfer(place, value)
          @bytes[place] = value
        end

        # What the DMA put there.
        def transferred(place) = @bytes[place]

        private

        def transferring?(dot) = dot > @transfer_after && dot <= @transfer_until
      end
    end
  end
end
