# frozen_string_literal: true

module Ruby
  module Gbc
    # The program inside the console that shows the logo and then starts the cartridge
    # (https://gbdev.io/pandocs/Power_Up_Sequence.html). The emulator has none, and starts in the state that it leaves;
    # who has one in a file can give it to the `Console`, as the Array of its bytes.
    module BootRom
      # The file is not a boot ROM of the console that is about to run it.
      class InvalidImage < Gbc::Error; end

      # The bytes of the boot ROM of a model. Any program of the right size may be one, so nothing else is checked. Raises
      # InvalidImage, or Ruby's own Errno error when the file cannot be read.
      def self.from_file(path, model)
        image = File.binread(path)
        size = model::BOOT_ROM_SIZE
        return image.bytes.freeze if image.bytesize == size

        sizes = "it has #{image.bytesize} bytes, and should have #{size}"
        raise InvalidImage, "#{path} is not a boot ROM of this console: #{sizes}"
      end
    end
  end
end

require_relative 'boot_rom/overlay'
