# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # The clock of the computer, in the seconds from the start of 1970 that the file of a save has.
      module TimeOfDay
        def self.timestamp = Time.now.to_i

        # Whether it counts the time that passes, with nobody to help it.
        def self.goes_on_alone? = true

        # How long ago that was. A save from the future, of a computer whose clock was wrong, is from now
        # (https://bgb.bircd.org/rtcsave.html).
        def self.seconds_since(timestamp) = [self.timestamp - timestamp, 0].max
      end
    end
  end
end
