# frozen_string_literal: true

require_relative 'sound/lost_length'
require_relative 'sound/envelope'
require_relative 'sound/sweep'
require_relative 'sound/pulse_clock'
require_relative 'sound/swept_pulse'
require_relative 'sound/pulse'
require_relative 'sound/wave'
require_relative 'sound/noise_counter'
require_relative 'sound/noise'

module Ruby
  module Gbc
    module Cgb
      # The channels of the sound that are not as on the DMG. They are those of revision E of the Color.
      module Sound
        CHANNELS = [SweptPulse, Pulse, Wave, Noise].freeze
      end
    end
  end
end
