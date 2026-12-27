# frozen_string_literal: true

require_relative 'controls'

module Ruby
  module Gbc
    module Frontends
      # What the menus have in common: what they draw with, and how they are driven. None of it knows the window: a menu
      # is a picture (Canvas), and gets the buttons as a game does.
      module Screens
      end
    end
  end
end

require_relative 'screens/pixel_font'
require_relative 'screens/colours'
require_relative 'screens/canvas'
require_relative 'screens/cursor'
require_relative 'screens/button_presses'
require_relative 'screens/choices'
require_relative 'screens/layout'
require_relative 'screens/shade'
require_relative 'screens/zoom'
