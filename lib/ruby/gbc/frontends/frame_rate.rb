# frozen_string_literal: true

require_relative 'monotonic_clock'

module Ruby
  module Gbc
    module Frontends
      # How many frames per second are being played, measured again at each second.
      class FrameRate
        SECONDS_MEASURED = 1.0

        def initialize(clock: MonotonicClock)
          @clock = clock
          @start = clock.call
          @frames = 0
          @per_second = nil
        end

        # A frame has just ended.
        def tick
          @frames += 1
          now = @clock.call
          seconds = now - @start
          return if seconds < SECONDS_MEASURED

          @per_second = @frames / seconds
          @start = now
          @frames = 0
        end

        def to_s = @per_second ? format('%.1f fps', @per_second) : '-- fps'
      end
    end
  end
end
