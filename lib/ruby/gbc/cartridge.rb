# frozen_string_literal: true

module Ruby
  module Gbc
    Cartridge = Data.define(:header, :rom)

    # A game cartridge: what its header declares, and its ROM as a frozen Array of bytes. Built by Cartridge::Loader.
    class Cartridge
      # Base class of every error raised while reading a ROM file.
      class Error < Gbc::Error; end

      # The file is not a Game Boy ROM: it has no whole header, or no logo.
      class InvalidImage < Error; end

      # The header has a code that the documentation does not list.
      class UnsupportedHeader < Error; end

      # The file is shorter than the ROM its header declares.
      class TruncatedImage < Error; end

      # Without this, a console session or a failed spec would print every byte of the ROM.
      def inspect = "#<#{self.class} #{header.title.inspect}, #{rom.size} bytes>"
    end
  end
end

require_relative 'cartridge/type'
require_relative 'cartridge/header'
require_relative 'cartridge/loader'
