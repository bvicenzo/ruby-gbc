# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # A game of the list. `name` and `tags` are those of its RomName.
        # `cgb_support` is that of its header (`Cartridge::Header`), or nil if we cannot read one.
        Rom = Data.define(:path, :name, :tags, :cgb_support, :has_save, :has_states)
      end
    end
  end
end
