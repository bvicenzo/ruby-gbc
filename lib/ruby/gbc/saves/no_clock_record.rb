# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # In the place of `ClockRecord`, for a cartridge with no clock: its file has the RAM and nothing more.
      module NoClockRecord
        SIZES = [0].freeze
        NO_BYTES = [].freeze

        def self.sizes = SIZES

        def self.times_set = 0

        def self.must_be_written_at_end? = false

        def self.starts_now? = false

        def self.load(_bytes) = nil

        def self.catch_up = nil

        def self.went_back(_clock, _saved_at) = nil

        def self.bytes = NO_BYTES
      end
    end
  end
end
