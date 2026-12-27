# frozen_string_literal: true

require_relative '../saves'
require_relative 'screens'
require_relative 'text_rows'

module Ruby
  module Gbc
    module Frontends
      # The list of the games of a folder: a menu that shows the one in focus while it plays by itself.
      module Browser
      end
    end
  end
end

require_relative 'browser/rom'
require_relative 'browser/rom_name'
require_relative 'browser/rom_list'
require_relative 'browser/screen'
require_relative 'browser/moving_picture'
require_relative 'browser/preview_files'
require_relative 'browser/preview'
require_relative 'browser/menu'
require_relative 'browser/empty_menu'
