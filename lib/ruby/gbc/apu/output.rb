# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # What comes after the channels: their mixer, the samples that it makes, and the filter that these go through.
      #
      # With no power in any converter the output is 0, and the capacitor of the filter stays as it is
      # (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior). So the filter takes the samples at each moment
      # when that changes, and not only at the end of a frame.
      class Output
        attr_reader :mixer

        def initialize
          @buffer = SampleBuffer.new
          @mixer = Mixer.new(@buffer)
          @filter = HighPassFilter.new(rate: SampleBuffer::RATE)
          @connected = false
          @samples = []
        end

        # Everything that is heard until a dot was played, and the channels go on until another.
        def make_room(dot, next_dot) = @buffer.make_room(dot, next_dot)

        # A program may have turned converters on or off, at a dot.
        def follow_converters(dot)
          connected = @mixer.connected?
          return if connected == @connected

          collect(dot)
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
          @filter.apply(samples) if @connected
          # Nobody takes them when there are more than those of two frames.
          @samples.clear if @samples.size > SampleBuffer::CAPACITY * SampleBuffer::SIDES
          @samples.concat(samples)
        end
      end
    end
  end
end
