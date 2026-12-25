# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # In the place of `TimeOfDay`, for a run that has to be the same on any day: no time passes while the game is
      # closed.
      module NoTimeOfDay
        # What a program writes when it does not know the time. It is so far in the future that who opens the save takes
        # it as from now (https://bgb.bircd.org/rtcsave.html).
        UNKNOWN = 0x7FFF_FFFF_7FFF_FFFF

        def self.timestamp = UNKNOWN

        def self.goes_on_alone? = false

        def self.seconds_since(_timestamp) = 0
      end
    end
  end
end
