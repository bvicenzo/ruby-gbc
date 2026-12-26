# frozen_string_literal: true

require_relative '../saves'
require_relative 'screens'

module Ruby
  module Gbc
    module Frontends
      # The menu over a game that is paused, or over the list of the games.
      module Pause
      end
    end
  end
end

require_relative 'pause/screen'
require_relative 'pause/slot_picker'
require_relative 'pause/menu'
