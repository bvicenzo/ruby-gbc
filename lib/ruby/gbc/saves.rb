# frozen_string_literal: true

require_relative '../gbc'

module Ruby
  module Gbc
    # What stays on the disk between two games. Like the frontends, it is outside the core, which never loads it
    # (docs/architecture.md, Layout and loading).
    module Saves
      # The file is not a save of the game that is about to be played. The message says why.
      class InvalidSave < Gbc::Error; end
    end
  end
end

require_relative 'saves/directory'
require_relative 'saves/battery_file'
require_relative 'saves/time_of_day'
require_relative 'saves/no_time_of_day'
require_relative 'saves/clock_record'
require_relative 'saves/no_clock_record'
require_relative 'saves/battery_keeper'
