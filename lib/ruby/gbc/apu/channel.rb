# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # What the four channels have in common: notes that start with a trigger, and that a length may end
      # (https://gbdev.io/pandocs/Audio.html). A channel is on from the start of a note until something ends it.
      #
      # Each kind of channel says how it plays: `write`, `run`, `trigger` and `reset`.
      class Channel
        # The registers that are in the same place in every channel, from its first address on.
        LENGTH = 1
        CONTROL = 4

        TRIGGER = Bits::BIT_7
        LENGTH_ENABLE = Bits::BIT_6

        # `number` is the channel's place in the mixer, from 0, and `longest_note` is in ticks of the length.
        def initialize(number, mixer:, sequencer:, longest_note:)
          @number = number
          @mixer = mixer
          @sequencer = sequencer
          @length = LengthCounter.new(longest_note)
          reset
        end

        # Whether a note plays, even at volume 0.
        def on? = @on

        # The DMG takes the length even with the power off.
        def load_length(value) = @length.load(value)

        def tick_length(dot)
          turn_off(dot) if @length.tick
        end

        # The whole sound lost its power. The length stays, in the DMG.
        def turn_off_power(dot)
          @length.turn_off
          @mixer.disconnect(@number, dot)
          reset
        end

        private

        def reset
          @on = false
          @next_step_dot = 0
        end

        def write_control(value, dot)
          triggered = (value & TRIGGER) != 0 # glossary: flag-set
          enabled = (value & LENGTH_ENABLE) != 0 # glossary: flag-set
          ended = @length.control(enabled:, triggered:, between_ticks: @sequencer.between_length_ticks?)

          turn_off(dot) if ended
          trigger(dot) if triggered
        end

        # The converter goes on, and has a digital 0.
        def turn_off(dot)
          return unless @on

          @on = false
          @mixer.play(@number, 0, dot)
        end

        # The converter loses its power, and that ends the note
        # (https://gbdev.io/pandocs/Audio_details.html#channels).
        def disconnect(dot)
          @on = false
          @mixer.disconnect(@number, dot)
        end
      end
    end
  end
end
