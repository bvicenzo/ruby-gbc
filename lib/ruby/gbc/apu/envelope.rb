# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # The volume of a channel, and how it goes up or down by itself
      # (https://gbdev.io/pandocs/Audio_Registers.html#ff12--aud1env-channel-1-volume--envelope).
      class Envelope
        # The bits of the register: the initial volume, the direction, and how many ticks there are in a step.
        INITIAL_VOLUME_SHIFT = 4
        UPWARDS = Bits::BIT_3
        PACE_MASK = 0b0000_0111
        # With all of these off, the converter of the channel has no power
        # (https://gbdev.io/pandocs/Audio_details.html#dacs).
        CONVERTER_BITS = 0b1111_1000

        LOUDEST = 15
        VOLUMES = 16
        # What a pace of 0 counts as (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        TICKS_WITHOUT_PACE = 8

        # From 0 to 15.
        attr_reader :volume

        def initialize
          @volume = 0
          write(0)
          @ticks_left = TICKS_WITHOUT_PACE
          @moving = false
        end

        def write(value)
          @initial_volume = value >> INITIAL_VOLUME_SHIFT # glossary: high-nibble
          @upwards = (value & UPWARDS) != 0 # glossary: flag-set
          @pace = value & PACE_MASK # glossary: low-bits
          @converter_on = (value & CONVERTER_BITS) != 0 # glossary: flag-set
        end

        # A write while the channel sounds changes the volume at once, and does not start the envelope again. Programs
        # use it to set the volume by hand (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior, "Zombie"
        # mode). The DMG differs from unit to unit, but for a write of $x8 over $x8, which always adds 1.
        def rewrite(value)
          upwards_before = @upwards
          volume = @volume + volume_added_by_hand
          write(value)
          volume = VOLUMES - volume if @upwards != upwards_before

          @volume = volume % VOLUMES
        end

        def converter_on? = @converter_on

        # A new note. When the next step of the sequencer moves the envelopes, that one does not count.
        def trigger(before_tick:)
          @volume = @initial_volume
          @moving = true
          @ticks_left = ticks_in_step
          @ticks_left += 1 if before_tick
        end

        # One of the 64 ticks in each second.
        def tick
          @ticks_left -= 1
          return unless @ticks_left.zero?

          @ticks_left = ticks_in_step
          move if @moving && @pace.positive?
        end

        private

        def ticks_in_step = @pace.zero? ? TICKS_WITHOUT_PACE : @pace

        def move
          volume = @upwards ? @volume + 1 : @volume - 1
          @moving = volume.between?(0, LOUDEST)
          @volume = volume if @moving
        end

        def volume_added_by_hand
          return 1 if @pace.zero? && @moving

          @upwards ? 0 : 2
        end
      end
    end
  end
end
