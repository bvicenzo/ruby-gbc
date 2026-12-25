# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # What comes after the channels: their mixer, the samples that it makes, and the filter that these go through.
      #
      # With no power in any converter the output is 0, and the capacitor of the filter stays as it is
      # (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior). So the filter takes the samples at each moment
      # when that changes, and not only at the end of a frame. The sample where it changes is in part before and in part
      # after.
      class Output
        attr_reader :mixer

        def initialize
          @buffer = SampleBuffer.new
          @mixer = Mixer.new(@buffer)
          @filter = HighPassFilter.new(rate: SampleBuffer::RATE)
          @connected = false
          # Of the sample that is not whole yet: in what part of it some converter has power, if nothing changes.
          @connected_part = 0.0
          @samples = []
        end

        # Everything that is heard until a dot was played, and the channels go on until another.
        def make_room(dot, next_dot) = @buffer.make_room(dot, next_dot)

        # A program may have turned converters on or off, at a dot.
        def follow_converters(dot)
          connected = @mixer.connected?
          return if connected == @connected

          collect(dot)
          part_left = @buffer.part_left(dot)
          @connected_part += connected ? part_left : -part_left
          @connected = connected
        end

        # The sound was for a long time as it is now.
        def rest = @filter.charge(*@mixer.levels)

        # The samples until a dot that nobody took yet.
        def finish(dot)
          collect(dot)

          @samples.tap { @samples = [] }
        end

        private

        def collect(dot)
          samples = @buffer.finish(dot)
          return if samples.empty?

          other_parts = @connected ? 1.0 : 0.0
          @filter.apply(samples, first_part: @connected_part, other_parts:)
          @connected_part = other_parts
          # Nobody takes them when there are more than those of two frames.
          @samples.clear if @samples.size > SampleBuffer::CAPACITY * SampleBuffer::SIDES
          @samples.concat(samples)
        end
      end
    end
  end
end
