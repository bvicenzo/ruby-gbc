# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # A game of the list. `title` and `file_name` are ready to be written (`Screens::PixelFont.printable`).
        # `cgb_support` is that of its header (`Cartridge::Header`), or nil if we cannot read one.
        Rom = Data.define(:path, :title, :file_name, :cgb_support, :has_save, :has_states)
      end
    end
  end
end
