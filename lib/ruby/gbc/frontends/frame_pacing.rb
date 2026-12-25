# frozen_string_literal: true

require_relative 'monotonic_clock'

module Ruby
  module Gbc
    module Frontends
      # Keeps the game at the pace of the real console, by waiting after each frame.
      #
      # The times at which the frames are due are a period apart from each other, and do not depend on when a wait ended.
      # A system always sleeps a little more than it is asked to, and that would add up.
      class FramePacing
        # The console draws a dot at each tick of a clock of 4.194304 MHz
        # (https://gbdev.io/pandocs/Specifications.html), which gives 59.73 frames per second.
        DOTS_PER_SECOND = 4_194_304
        PERIOD = Ppu::FrameTiming::DOTS_PER_FRAME / DOTS_PER_SECOND.to_f

        # `clock` gives the time in seconds, and `sleeper` sleeps for the seconds that it is given.
        def initialize(clock: MonotonicClock, sleeper: Kernel.method(:sleep))
          @clock = clock
          @sleeper = sleeper
          @due = clock.call + PERIOD
        end

        # With this pace nobody hears the sound.
        def play(_samples) = nil

        # Waits until the frame is due. When it is late by a whole frame or more, the computer cannot keep up, and the
        # count starts again from now: the frames that follow do not hurry to make up for it.
        def wait
          now = @clock.call
          @sleeper.call(@due - now) if now < @due
          @due = now >= @due + PERIOD ? now + PERIOD : @due + PERIOD
        end
      end
    end
  end
end
