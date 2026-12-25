# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # Slides the pitch of the first channel, up or down
      # (https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1). It keeps a copy of the period of its
      # own, its shadow, and at each step adds to it, or takes from it, a part of itself.
      class Sweep
        # The bits of the register: how many ticks there are in a step, the direction, and how small the part is.
        PACE_SHIFT = 4
        PACE_MASK = 0b0111
        DOWNWARDS = Bits::BIT_3
        SHIFT_MASK = 0b0000_0111

        HIGHEST_PERIOD = 0x7FF
        # What a pace of 0 counts as (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        TICKS_WITHOUT_PACE = 8

        # The period to play from now on.
        attr_reader :period

        def initialize
          @period = 0
          @working = false
          @overflowed = false
          @went_down = false
          @ticks_left = TICKS_WITHOUT_PACE
          write(0)
        end

        # Going from down to up after a computation that went down also silences the channel
        # (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        def write(value)
          @pace = (value >> PACE_SHIFT) & PACE_MASK # glossary: bit-field
          @downwards = (value & DOWNWARDS) != 0 # glossary: flag-set
          @shift = value & SHIFT_MASK # glossary: low-bits
          @overflowed = true if @went_down && !@downwards
        end

        # Whether the period got too high, which silences the channel until the next note.
        def overflowed? = @overflowed

        # A new note, with the period that the program chose. A tick that is about to come may not count.
        def trigger(period, before_tick:)
          @period = period
          @overflowed = false
          @went_down = false
          @ticks_left = ticks_in_step
          @ticks_left += 1 if before_tick
          @working = @pace.positive? || @shift.positive?
          next_period if @shift.positive?
        end

        # One of the 128 ticks in each second. Tells whether the period changed.
        def tick
          @ticks_left -= 1
          return false unless @ticks_left.zero?

          @ticks_left = ticks_in_step
          @working && @pace.positive? && moved?
        end

        private

        def ticks_in_step = @pace.zero? ? TICKS_WITHOUT_PACE : @pace

        # The hardware computes the period after the new one too, only to see whether it would be too high.
        def moved?
          period = next_period
          return false if @overflowed || @shift.zero?

          @period = period
          next_period
          true
        end

        def next_period
          part = @period >> @shift
          period = @downwards ? @period - part : @period + part
          @went_down = true if @downwards
          @overflowed = true if period > HIGHEST_PERIOD

          period
        end
      end
    end
  end
end
