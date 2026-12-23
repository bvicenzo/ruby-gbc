# frozen_string_literal: true

module Ruby
  module Gbc
    class Cartridge
      # Reads a ROM file into a Cartridge. The file is the contents of the ROM and nothing more, so the header is at the
      # address where the console sees it. MMM01 cartridges are the exception (docs/architecture.md, Known gaps).
      module Loader
        # Raises the errors of `from_bytes`, or Ruby's own Errno error when the file cannot be read.
        def self.from_file(path) = from_bytes(File.binread(path))

        # Raises InvalidImage or UnsupportedHeader when the header cannot be read, and TruncatedImage when the image is
        # shorter than the ROM its header declares. A longer image is kept whole: some test ROMs declare less than they
        # have, and use all of it.
        def self.from_bytes(image)
          header = Header.parse(image)
          ensure_complete(image, header.rom_size)

          Cartridge.new(header:, rom: image.bytes.freeze)
        end

        def self.ensure_complete(image, declared_size)
          return if image.bytesize >= declared_size

          raise TruncatedImage, "incomplete ROM: it has #{image.bytesize} bytes, but declares #{declared_size}"
        end
        private_class_method :ensure_complete
      end
    end
  end
end
