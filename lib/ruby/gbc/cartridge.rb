# frozen_string_literal: true

module Ruby
  module Gbc
    # A game cartridge: what its header declares and the contents of its ROM.
    class Cartridge
      # Base class of every error raised while reading a ROM file.
      class Error < Gbc::Error; end

      # The file is not a Game Boy ROM: it has no whole header, or no logo.
      class InvalidImage < Error; end

      # The header has a code that the documentation does not list.
      class UnsupportedHeader < Error; end
    end
  end
end

require_relative 'cartridge/type'
require_relative 'cartridge/header'
