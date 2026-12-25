# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # Adds the channels up into the two sides of the sound, left and right.
      #
      # Each channel has a converter from its number, 0 to 15, to an analog level from 1 to -1: the larger the number,
      # the lower the level (https://gbdev.io/pandocs/Audio_details.html#dacs). With no power, it gives 0. We count in
      # fifteenths, so that every level is a whole number.
      class Mixer
        CHANNELS = 4
        HIGHEST_LEVEL = 15
        DISCONNECTED = 0

        # The panning has a bit for each channel and side, the left ones in the high nibble. The volume has 3 bits for
        # each side, and 0 is not silence (https://gbdev.io/pandocs/Audio_Registers.html#global-control-registers).
        LEFT_SHIFT = 4
        VOLUME_MASK = 0b0111
        LOUDEST_VOLUME = 8
        # A level of 1 in a sample. The 4 channels at the highest level and volume have to fit in the 16 bits of a
        # sample, whose highest number is 32 767. The filter that comes later may double it, when the sound goes from
        # one end to the other.
        LOUDNESS = 32_767 / (2 * CHANNELS * HIGHEST_LEVEL * LOUDEST_VOLUME)

        def initialize(samples)
          @samples = samples
          @levels = Array.new(CHANNELS, DISCONNECTED)
          @panning = 0
          @volume = 0
          @left_gains = Array.new(CHANNELS, 0)
          @right_gains = Array.new(CHANNELS, 0)
        end

        # A channel gives a number, from 0 to 15, from this dot on.
        def play(channel, number, dot) = change_level(channel, HIGHEST_LEVEL - (2 * number), dot)

        # The converter of a channel lost its power.
        def disconnect(channel, dot) = change_level(channel, DISCONNECTED, dot)

        # Whether any converter has power. The level of one that has is never 0, because it is an odd number.
        def connected? = @levels.any? { |level| level != DISCONNECTED }

        # What a channel gives to its converter now, from 0 to 15. With no power there it gives 0.
        def number_of(channel)
          level = @levels[channel]

          level == DISCONNECTED ? 0 : (HIGHEST_LEVEL - level) / 2
        end

        # What is heard now, on the left and on the right.
        def levels
          [@left_gains, @right_gains].map { |gains| gains.zip(@levels).sum { |gain, level| gain * level } }
        end

        # A write to the register of the panning, $FF25.
        def pan(value, dot)
          @panning = value
          change_gains(dot)
        end

        # A write to the register of the volume, $FF24.
        def amplify(value, dot)
          @volume = value
          change_gains(dot)
        end

        private

        def change_level(channel, level, dot)
          change = level - @levels[channel]
          return if change.zero?

          @levels[channel] = level
          @samples.change(dot, change * @left_gains[channel], change * @right_gains[channel])
        end

        def change_gains(dot)
          left_volume = volume_of(@volume >> LEFT_SHIFT) # glossary: high-nibble
          right_volume = volume_of(@volume)

          CHANNELS.times do |channel|
            left_gain = heard?(channel + LEFT_SHIFT) ? left_volume : 0
            right_gain = heard?(channel) ? right_volume : 0
            level = @levels[channel]
            @samples.change(
              dot,
              level * (left_gain - @left_gains[channel]),
              level * (right_gain - @right_gains[channel])
            )
            @left_gains[channel] = left_gain
            @right_gains[channel] = right_gain
          end
        end

        def volume_of(bits)
          ((bits & VOLUME_MASK) + 1) * LOUDNESS # glossary: low-bits
        end

        def heard?(bit) = @panning.anybits?(1 << bit)
      end
    end
  end
end
