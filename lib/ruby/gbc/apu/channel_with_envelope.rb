# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # A channel that is either high, at the volume of an envelope, or low, at 0: the pulses and the noise. Each kind
      # says when it is high, in `@high`, and when the first step of a note comes, in `start_note`.
      class ChannelWithEnvelope < Channel
        ENVELOPE = 2

        # https://gbdev.io/pandocs/Audio_Registers.html#ff11--aud1len-channel-1-length-timer--duty-cycle
        LONGEST_NOTE = 64

        def initialize(number, mixer:, sequencer:)
          super(number, mixer:, sequencer:, longest_note: LONGEST_NOTE)
        end

        # The three moments of the envelope.
        def count_envelope = @envelope.count

        def prepare_envelope
          @envelope.prepare if @on
        end

        def move_envelope(dot)
          @envelope.move
          play(dot) if @on
        end

        private

        def reset
          super
          @envelope = new_envelope
          @high = false
        end

        def new_envelope = Envelope.new

        def write_envelope(value, dot)
          @on ? @envelope.rewrite(value) : @envelope.write(value)

          @envelope.converter_on? ? play(dot) : disconnect(dot)
        end

        def trigger(dot)
          @envelope.trigger(before_tick: @sequencer.before_envelope_tick?(dot))
          return unless @envelope.converter_on?

          start_note(dot)
          @on = true
          play(dot)
        end

        def play(dot)
          @mixer.play(@number, @on && @high ? @envelope.volume : 0, dot)
        end
      end
    end
  end
end
