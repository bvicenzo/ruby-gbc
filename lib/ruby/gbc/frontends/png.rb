# frozen_string_literal: true

require 'zlib'

module Ruby
  module Gbc
    module Frontends
      # Turns the picture of the console into the contents of a PNG file (https://www.w3.org/TR/png-3/). The file is a
      # signature and then chunks: the header, the pixels compressed by zlib, and an empty one that ends it.
      module Png
        # https://www.w3.org/TR/png-3/#5PNG-file-signature
        SIGNATURE = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A].pack('C*').freeze

        # The fields of the header after the size (https://www.w3.org/TR/png-3/#11IHDR).
        BITS_PER_CHANNEL = 8
        RED_GREEN_AND_BLUE = 2
        ONLY_COMPRESSION_METHOD = 0
        ONLY_FILTER_METHOD = 0
        NO_INTERLACE = 0
        HEADER_FORMAT = 'NNC5'

        # Each row may be written as its difference from its neighbours, to compress better, and says how in its first
        # byte (https://www.w3.org/TR/png-3/#9Filter-types). Ours are written as they are.
        NO_FILTER = "\0".b.freeze

        # How many places the channels of a colour of the frame buffer are above the lowest bit: red, green and blue
        # (docs/architecture.md, Frame buffer contract).
        CHANNEL_POSITIONS = [0, 5, 10].freeze
        CHANNEL_WIDTH = 5

        # `frame_buffer` has 160 × 144 colours of 15 bits, row by row.
        def self.encode(frame_buffer)
          rgb = frame_buffer.to_h { |colour| [colour, bytes_of(colour)] }
          rows = frame_buffer.each_slice(Ppu::Picture::WIDTH).map { |row| NO_FILTER + rgb.values_at(*row).join }

          SIGNATURE + chunk('IHDR', header) + chunk('IDAT', Zlib.deflate(rows.join)) + chunk('IEND', '')
        end

        def self.header
          [
            Ppu::Picture::WIDTH,
            Ppu::Picture::HEIGHT,
            BITS_PER_CHANNEL,
            RED_GREEN_AND_BLUE,
            ONLY_COMPRESSION_METHOD,
            ONLY_FILTER_METHOD,
            NO_INTERLACE
          ].pack(HEADER_FORMAT)
        end
        private_class_method :header

        def self.bytes_of(colour)
          CHANNEL_POSITIONS
            .map { |position| widen(Bits.bit_field(colour, position:, width: CHANNEL_WIDTH)) }
            .pack('C*')
        end
        private_class_method :bytes_of

        # From the 5 bits of a channel to 8. Its highest bits fill the 3 new ones, so that the darkest stays 0 and the
        # brightest becomes 255 (https://github.com/c-sp/game-boy-test-roms/blob/master/src/howto/blargg.md).
        def self.widen(level)
          new_bits = BITS_PER_CHANNEL - CHANNEL_WIDTH

          (level << new_bits) | (level >> (CHANNEL_WIDTH - new_bits))
        end
        private_class_method :widen

        # Its size, its type, its data, and a checksum of the last two (https://www.w3.org/TR/png-3/#5Chunk-layout).
        def self.chunk(type, data)
          [data.bytesize].pack('N') + type + data + [Zlib.crc32(type + data)].pack('N')
        end
        private_class_method :chunk
      end
    end
  end
end
