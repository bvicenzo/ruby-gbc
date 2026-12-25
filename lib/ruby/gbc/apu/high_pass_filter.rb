# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # Takes the constant part out of the sound, as a capacitor in the console does. The converters of the channels
      # give a level that is not the middle even when nothing plays, and without this the cone of the speaker would stay
      # moved, and each change of it would be heard as a pop (https://gbdev.io/pandocs/Audio_details.html#mixer).
      #
      # The capacitor of each side goes little by little to the level that comes in, and what goes out is the
      # difference.
      class HighPassFilter
        # How much of the difference is left after a dot, in a DMG
        # (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior, the code at the end).
        LEFT_AFTER_A_DOT = 0.999958

        # `rate` is how many samples there are in a second.
        def initialize(rate:)
          dots_per_sample = SampleBuffer::DOTS_PER_SECOND / rate.to_f
          @left_after_a_sample = LEFT_AFTER_A_DOT**dots_per_sample
          charge(0, 0)
        end

        # Each side was at a level for so long that it became the middle.
        def charge(left, right)
          @left_capacitor = left.to_f
          @right_capacitor = right.to_f
        end

        # Changes the samples, where the left and the right come in turns, and gives them back. The capacitor is only
        # connected while some converter has power: in what part of the first sample, and in what part of the others.
        def apply(samples, first_part: 1.0, other_parts: 1.0)
          position = 0
          part = first_part
          while position < samples.size
            left = samples[position] - (@left_capacitor * part)
            right = samples[position + 1] - (@right_capacitor * part)
            part = other_parts
            @left_capacitor += left - (left * @left_after_a_sample)
            @right_capacitor += right - (right * @left_after_a_sample)
            samples[position] = left.round
            samples[position + 1] = right.round
            position += SampleBuffer::SIDES
          end

          samples
        end
      end
    end
  end
end
