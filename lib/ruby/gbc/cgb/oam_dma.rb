# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The OAM DMA of the Color, whose work RAM has wires of its own
      # (https://gbdev.io/pandocs/OAM_DMA_Transfer.html#oam-dma-bus-conflicts). What else is not as on the DMG is in no
      # document. It comes from the sources of SameBoy
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, `is_addr_in_dma_use`) and Gambatte
      # (https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/memory.cpp), and Gambatte's
      # `oamdma` ROMs judge it.
      class OamDma < Gbc::OamDma
        # From here on there is nothing to copy. The original has the echo of its work RAM.
        NOTHING_START = 0xE000
        NOTHING = 0xFF
        # The bit of an address of work RAM that chooses between $C000 and $D000.
        SECOND_BANK = 0x1000

        # An access to work RAM gets there even when the DMA reads the cartridge, and yet it is a conflict.
        def conflict?(address, dot)
          return false if address >= Bus::OBJECT_MEMORY_START || dot > @end
          return !video?(@source) if address >= WORK_RAM_START

          !copies_work_ram? && super
        end

        def read_in_conflict(address, dot)
          byte = super
          spoil(dot, 0) if video?(@source) && !reaches_work_ram?(address)
          byte
        end

        def byte_in_conflict(address, dot)
          reaches_work_ram?(address) ? @bus.source_byte(reached_address(address)) : super
        end

        def write_in_conflict(address, value, dot)
          if address >= WORK_RAM_START
            @bus.write_work_ram(reached_address(address), value) if reaches_work_ram?(address)
          else
            spoil(dot, video?(@source) ? 0 : value)
          end
        end

        # A DMA to video RAM has just copied this byte, of this address, and both were on the wires. If this DMA was
        # copying one too, it takes that one instead, and puts it where the low byte of the address says.
        def video_dma_copied(address, byte)
          dot = @bus.elapsed_dots
          catch_up(dot)
          return unless copies_at?(dot)

          place = address & Bits::BYTE_MASK # glossary: low-byte
          return if place >= SIZE

          @object_memory.prepare_transfer(dot)
          @object_memory.transfer(place, byte)
        end

        private

        # Whether a machine cycle that copies a byte ends at this dot.
        def copies_at?(dot) = dot > @start && dot <= @end && ((dot - @start) % @dots_per_byte).zero?

        def copies_work_ram? = @source >= WORK_RAM_START && @source < NOTHING_START

        def reaches_work_ram?(address) = address >= WORK_RAM_START && !copies_work_ram?

        # The DMA has the wire that chooses the bank.
        def reached_address(address)
          (address & ~SECOND_BANK) | (@source & SECOND_BANK) # glossary: bits-off, bits-on
        end

        def source_byte(address) = @source >= NOTHING_START ? NOTHING : super
      end
    end
  end
end
