# frozen_string_literal: true

require_relative 'config'
require_relative 'pause'
require_relative 'text_rows'

module Ruby
  module Gbc
    module Frontends
      # The screens where who plays changes what the config file has. Each change is done at once.
      module Settings
        # What opens each of them, by the entry of the menu (Pause::Menu). `preferences` are the
        # CommandLine::Preferences, and `presses` the Screens::ButtonPresses of the menu.
        def self.screens(preferences:, window:, presses:)
          {
            settings: -> { Panel.new(preferences) },
            controls: -> { Controls.new(preferences:, window:, presses:) }
          }
        end
      end
    end
  end
end

require_relative 'settings/input_labels'
require_relative 'settings/screen'
require_relative 'settings/panel'
require_relative 'settings/capture'
require_relative 'settings/controls'
