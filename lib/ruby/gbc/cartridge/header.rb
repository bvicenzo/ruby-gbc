# frozen_string_literal: true

module Ruby
  module Gbc
    class Cartridge
      Header = Data.define(
        :title,
        :title_bytes,
        :by_nintendo,
        :cgb_support,
        :type,
        :rom_size,
        :ram_size,
        :checksum,
        :checksum_valid
      )

      # The cartridge's identity card, $0100-$014F of the ROM, decoded. Every address and code comes from
      # https://gbdev.io/pandocs/The_Cartridge_Header.html. The sizes are in bytes and are what the header declares, even
      # when it contradicts itself or the file.
      #
      # `cgb_support` says whether the game uses the Color: `:none`, `:optional`, or `:required` for the ones made for
      # the Color alone. `title_bytes` are the 16 of the title as they are, whatever they became later. `checksum` is the
      # byte in the ROM, right or wrong.
      class Header
        SIZE = 0x0150

        LOGO_ADDRESS = 0x0104
        # The DMG compares the whole logo and the Color only its top half, so an ordinary cartridge that some console would
        # start has these bytes. The exceptions have hardware of their own that swaps the logo while the console reads it,
        # and we refuse them (https://gbdev.io/pandocs/Power_Up_Sequence.html#bypass).
        LOGO_TOP_HALF = ['CEED6666CC0D000B03730083000C000D0008111F8889000E'].pack('H*').freeze

        TITLE_ADDRESS = 0x0134
        TITLE_LENGTH = 16
        # In a cartridge that supports the Color, the last byte of the title became the CGB flag.
        CGB_TITLE_LENGTH = 15
        UP_TO_THE_FIRST_ZERO = 'Z*'
        # In the notation of String#tr: everything but the characters from space to tilde.
        NOT_PRINTABLE = '^ -~'

        CGB_FLAG_ADDRESS = 0x0143
        SUPPORTS_CGB = 0b1000_0000
        REQUIRES_CGB = 0b1100_0000

        # Who published the game: a byte in the old cartridges, and two characters in those where that byte is $33.
        OLD_LICENSEE_ADDRESS = 0x014B
        USES_NEW_LICENSEE = 0x33
        OLD_NINTENDO = 0x01
        NEW_LICENSEE_ADDRESS = 0x0144
        NEW_LICENSEE_LENGTH = 2
        NEW_NINTENDO = '01'

        TYPE_ADDRESS = 0x0147

        ROM_SIZE_ADDRESS = 0x0148
        # By code, $00 to $08: 32 KiB doubled at each step. $52 to $54 are left out: Pan Docs calls them likely
        # inaccurate, and no ROM is known to use them.
        ROM_SIZES = Array.new(9) { |code| 32 * KIBIBYTE * (2**code) }.freeze

        RAM_SIZE_ADDRESS = 0x0149
        # By code, $00 to $05. Pan Docs calls $01 unused; the 2 KiB are those of the unofficial documents and of SameBoy
        # (plans/01-cartridge-and-header.md, decision 5).
        RAM_SIZES = [0, 2, 8, 32, 128, 64].map { |kibibytes| kibibytes * KIBIBYTE }.freeze

        CHECKSUMMED_ADDRESSES = (0x0134..0x014C)
        CHECKSUM_ADDRESS = 0x014D

        # Reads the header of a ROM image, a String with its bytes. Raises InvalidImage when the image is not a Game Boy
        # ROM, and UnsupportedHeader when it has a code that we do not support.
        def self.parse(image)
          ensure_game_boy_rom(image)
          cgb_flag = image.getbyte(CGB_FLAG_ADDRESS)

          new(
            title: title(image, cgb_flag),
            title_bytes: image.byteslice(TITLE_ADDRESS, TITLE_LENGTH).b.freeze,
            by_nintendo: nintendo?(image),
            cgb_support: cgb_support(cgb_flag),
            type: Type.from_code(image.getbyte(TYPE_ADDRESS)),
            rom_size: size('ROM', ROM_SIZES, image.getbyte(ROM_SIZE_ADDRESS)),
            ram_size: size('RAM', RAM_SIZES, image.getbyte(RAM_SIZE_ADDRESS)),
            checksum: image.getbyte(CHECKSUM_ADDRESS),
            checksum_valid: computed_checksum(image) == image.getbyte(CHECKSUM_ADDRESS)
          )
        end

        def self.ensure_game_boy_rom(image)
          if image.bytesize < SIZE
            raise InvalidImage, "not a Game Boy ROM: it has #{image.bytesize} bytes, and the header needs #{SIZE}"
          end
          return if image.byteslice(LOGO_ADDRESS, LOGO_TOP_HALF.bytesize).b == LOGO_TOP_HALF

          raise InvalidImage, 'not a Game Boy ROM: it does not have the logo that the console checks at $0104'
        end
        private_class_method :ensure_game_boy_rom

        def self.title(image, cgb_flag)
          length = cgb_flag.anybits?(SUPPORTS_CGB) ? CGB_TITLE_LENGTH : TITLE_LENGTH
          title_bytes = image.byteslice(TITLE_ADDRESS, length).unpack1(UP_TO_THE_FIRST_ZERO)

          title_bytes.tr(NOT_PRINTABLE, '?').encode(Encoding::UTF_8).freeze
        end
        private_class_method :title

        def self.nintendo?(image)
          old_licensee = image.getbyte(OLD_LICENSEE_ADDRESS)
          return old_licensee == OLD_NINTENDO unless old_licensee == USES_NEW_LICENSEE

          image.byteslice(NEW_LICENSEE_ADDRESS, NEW_LICENSEE_LENGTH).b == NEW_NINTENDO
        end
        private_class_method :nintendo?

        def self.cgb_support(cgb_flag)
          return :none if cgb_flag.nobits?(SUPPORTS_CGB)

          cgb_flag.allbits?(REQUIRES_CGB) ? :required : :optional
        end
        private_class_method :cgb_support

        def self.size(memory, sizes, code)
          sizes.fetch(code) { raise UnsupportedHeader, format('unknown %<memory>s size $%<code>02X', memory:, code:) }
        end
        private_class_method :size

        # The sum the boot ROM makes before it starts the game.
        def self.computed_checksum(image)
          image
            .byteslice(CHECKSUMMED_ADDRESSES)
            .each_byte
            .reduce(0) { |checksum, byte| Bits.wrap_to_byte(checksum - byte - 1) }
        end
        private_class_method :computed_checksum

        # Whether the stored checksum is the one that the boot ROM computes. The console does not start a game with a wrong
        # one; we do.
        def checksum_valid? = checksum_valid

        def by_nintendo? = by_nintendo

        # The sum with which the boot ROM of the Color knows a game
        # (https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes).
        def title_checksum = Bits.wrap_to_byte(title_bytes.sum)
      end
    end
  end
end
