# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # Ends the note of a channel after some time (https://gbdev.io/pandocs/Audio.html#length-timer). The program gives
      # it a number, and turns it on. The count goes down 256 times a second, and at 0 the channel is silent.
      #
      # The odd cases are in https://gbdev.io/pandocs/Audio_details.html#obscure-behavior.
      class LengthCounter
        # `size` is the longest count.
        def initialize(size)
          @size = size
          @count = 0
          @enabled = false
        end

        # The larger the number, the shorter the note. The number has no more bits than the size takes.
        def load(value)
          @count = @size - (value & (@size - 1)) # glossary: low-bits
        end

        # One of the 256 ticks in each second. Tells whether the note ends with it.
        def tick
          @enabled && over_after_count?
        end

        # What the control register of the channel does to the count. Tells whether that ends the note.
        #
        # `between_ticks` is whether the next step of the sequencer does not count lengths. Then the count goes down at
        # once when it is turned on, and also when a trigger fills it up.
        def control(enabled:, triggered:, between_ticks:)
          ended = enabled && !@enabled && between_ticks && over_after_count?
          @enabled = enabled
          return ended unless triggered

          refill(between_ticks) if @count.zero?
          false
        end

        # The sound was turned off. The DMG keeps the counts (https://gbdev.io/pandocs/Audio_Registers.html, the note
        # about the power of the APU).
        def turn_off
          @enabled = false
        end

        # Nothing is left of it.
        def empty
          @count = 0
        end

        private

        def refill(between_ticks)
          @count = @size
          over_after_count? if @enabled && between_ticks
        end

        def over_after_count?
          return false if @count.zero?

          @count -= 1
          @count.zero?
        end
      end
    end
  end
end
