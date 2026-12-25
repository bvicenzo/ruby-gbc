# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Copies to video RAM for the DMA of the Color, in blocks of 16 bytes, which are one tile. It remembers from where
      # and to where, and the next copy goes on from there
      # (https://gbdev.io/pandocs/VDMA.html#source-and-destination).
      class BlockCopier
        # The halves of the two addresses.
        SOURCE_HIGH = 0xFF51
        SOURCE_LOW = 0xFF52
        DESTINATION_HIGH = 0xFF53
        DESTINATION_LOW = 0xFF54
        ADDRESSES = [SOURCE_HIGH, SOURCE_LOW, DESTINATION_HIGH, DESTINATION_LOW].freeze

        SIZE = 16
        # "The four lower bits of this address will be ignored and treated as 0."
        BLOCK_START_BITS = 0b1111_0000

        # "The upper 4 bits are ignored during a transfer, but they keep counting up." The first 3 of them are ignored
        # because the address is in video RAM, whose 8 KiB take the other 13.
        OFFSET_MASK = Ppu::VideoMemory::SIZE - 1

        # "Each 16-byte copy takes 8 µs", at both speeds, and there are 4 194 304 dots in a second
        # (https://gbdev.io/pandocs/VDMA.html#transfer-timings).
        DOTS_PER_BYTE = 2

        # The memories that are not a source: video RAM, and all that is after work RAM. Pan Docs says that the first
        # gives garbage, and that nobody has tested the others. Gambatte's `dma/dma_*_read` want $FF from both
        # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/dma, plans/29-vram-dma.md,
        # decision 9).
        NO_SOURCE_BLOCKS = [Ppu::VideoMemory::START, OamDma::NOTHING_START]
          .map { |start| start >> Bus::BLOCK_ADDRESS_WIDTH }
          .freeze

        # `oam_dma` is told of each byte, because the two may run at the same time. Pan Docs does not know the addresses
        # that the boot ROM leaves, and here they are 0.
        def initialize(bus:, video_memory:, oam_dma:)
          @bus = bus
          @video_memory = video_memory
          @oam_dma = oam_dma
          @source = 0
          @destination = 0
          @past_the_end = false
        end

        # A program changes a half of one of the addresses. The address of the register is one of `ADDRESSES`.
        def write(address, value)
          case address
          when SOURCE_HIGH then @source = with_high_byte(@source, value)
          when SOURCE_LOW then @source = with_block_start(@source, value)
          when DESTINATION_HIGH then @destination = with_high_byte(@destination, value)
          else @destination = with_block_start(@destination, value)
          end
        end

        # The clock goes on during the copy, and the CPU waits.
        def copy_block
          SIZE.times do
            @bus.skip(DOTS_PER_BYTE)
            copy_byte
          end
        end

        # The same, with no time passing.
        def copy_block_at_once
          SIZE.times { copy_byte }
        end

        # Whether the last block was the one before the address $FFFF, which ends any copy.
        def past_the_end? = @past_the_end

        private

        def with_high_byte(address, value)
          (value << 8) | (address & Bits::BYTE_MASK) # glossary: combine-bytes
        end

        def with_block_start(address, value)
          (address & ~Bits::BYTE_MASK) | (value & BLOCK_START_BITS) # glossary: replace-bits
        end

        def copy_byte
          byte = source_byte
          @oam_dma.video_dma_copied(@source, byte)
          @video_memory.write(Ppu::VideoMemory::START | (@destination & OFFSET_MASK), byte) # glossary: low-bits
          @source = (@source + 1) & Bits::WORD_MASK # glossary: wrap-to-word
          @destination = (@destination + 1) & Bits::WORD_MASK # glossary: wrap-to-word
          @past_the_end = @destination.zero?
        end

        def source_byte
          block = @source >> Bus::BLOCK_ADDRESS_WIDTH # glossary: block-number

          NO_SOURCE_BLOCKS.include?(block) ? OamDma::NOTHING : @bus.source_byte(@source)
        end
      end
    end
  end
end
