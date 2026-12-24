# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # Seconds that only go forward, even when somebody sets the computer's clock.
      module MonotonicClock
        def self.call = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
