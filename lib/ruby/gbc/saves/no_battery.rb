# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # In the place of `BatteryKeeper`, for a cartridge with nothing to keep.
      module NoBattery
        def self.frame_ended = nil

        def self.catch_up = nil

        def self.went_back(_saved_at) = nil

        def self.finish = nil
      end
    end
  end
end
