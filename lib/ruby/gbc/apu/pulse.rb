# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # A channel whose wave has only two levels, high and low
      # (https://gbdev.io/pandocs/Audio_details.html#pulse-channels-ch1-ch2). The wave has 8 steps, and the period says
      # how long each one lasts. The channel is on from the start of a note, its trigger, until something ends it.
      class Pulse
        # The registers of a channel, from its first address on.
        LENGTH = 1
        ENVELOPE = 2
        PERIOD_LOW = 3
        CONTROL = 4

        TRIGGER = Bits::BIT_7
        LENGTH_ENABLE = Bits::BIT_6
        PERIOD_HIGH_MASK = 0b0111

        LONGEST_NOTE = 64
        # The steps in which each wave is high, for the 4 duties: 12.5%, 25%, 50% and 75%
        # (https://gbdev.io/pandocs/Audio_Registers.html#ff11--aud1len-channel-1-length-timer--duty-cycle).
        WAVES = [
          [0, 0, 0, 0, 0, 0, 0, 1],
          [1, 0, 0, 0, 0, 0, 0, 1],
          [1, 0, 0, 0, 0, 1, 1, 1],
          [0, 1, 1, 1, 1, 1, 1, 0]
        ].each(&:freeze).freeze
        DUTY_SHIFT = 6
        STEP_MASK = 8 - 1

        # The period counts up from its value to 2048, once in 4 dots.
        PERIOD_END = 2048
        DOTS_PER_UNIT = 4

        # What the first step of a note lasts beyond the others: after a silence, and when another note was playing
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, sample_countdown of GB_IO_NR14 and GB_IO_NR24).
        DELAY_AFTER_SILENCE_IN_DOTS = 8
        DELAY_AFTER_NOTE_IN_DOTS = 4

        # `number` is the channel's place in the mixer, from 0.
        def initialize(number, mixer:, sequencer:)
          @number = number
          @mixer = mixer
          @sequencer = sequencer
          @length = LengthCounter.new(LONGEST_NOTE)
          reset
        end

        # Whether a note plays, even at volume 0.
        def on? = @on

        # A write to one of its registers, at a dot. The channel has already run until then.
        def write(register, value, dot)
          case register
          when LENGTH then write_length(value)
          when ENVELOPE then write_envelope(value, dot)
          when PERIOD_LOW then @period = (@period & ~Bits::BYTE_MASK) | value # glossary: replace-bits
          when CONTROL then write_control(value, dot)
          end
        end

        # The DMG takes the length even with the power off.
        def load_length(value) = @length.load(value)

        # Plays until a dot.
        def run(dot)
          return if !@running || dot < @next_step_dot
          return skip_steps(dot) if !@on || @envelope.volume.zero?

          while @next_step_dot <= dot
            @step = (@step + 1) & STEP_MASK # glossary: low-bits
            @high = @wave[@step] == 1
            play(@next_step_dot)
            @next_step_dot += dots_per_step
          end
        end

        # Puts the wave in some step, which ends at a dot.
        def go_on_from(wave_step:, next_step_dot:)
          @step = wave_step
          @high = @wave[wave_step] == 1
          @next_step_dot = next_step_dot
        end

        def tick_length(dot)
          turn_off(dot) if @length.tick
        end

        def tick_envelope(dot)
          @envelope.tick
          play(dot) if @on
        end

        # The whole sound lost its power. The length stays, in the DMG.
        def turn_off_power(dot)
          @length.turn_off
          @mixer.disconnect(@number, dot)
          reset
        end

        private

        def reset
          @envelope = Envelope.new
          @wave = WAVES.first
          @period = 0
          @step = 0
          @next_step_dot = 0
          @high = false
          @on = false
          # Whether the wave goes on. In the DMG it does so after a note ends, until the converter loses its power
          # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, square_clock_active).
          @running = false
        end

        def write_length(value)
          @wave = WAVES[value >> DUTY_SHIFT] # glossary: bit-field
          @length.load(value)
        end

        def write_envelope(value, dot)
          @on ? @envelope.rewrite(value) : @envelope.write(value)
          return play(dot) if @envelope.converter_on?

          @on = false
          @running = false
          @mixer.disconnect(@number, dot)
        end

        def write_control(value, dot)
          @period = ((value & PERIOD_HIGH_MASK) << 8) | (@period & Bits::BYTE_MASK) # glossary: combine-bytes
          triggered = (value & TRIGGER) != 0 # glossary: flag-set
          enabled = (value & LENGTH_ENABLE) != 0 # glossary: flag-set
          ended = @length.control(enabled:, triggered:, between_ticks: @sequencer.between_length_ticks?)

          turn_off(dot) if ended
          trigger(dot) if triggered
        end

        # A note does not go back to the start of the wave. After a silence it is low until the next step.
        def trigger(dot)
          @envelope.trigger(before_tick: @sequencer.before_envelope_tick?(dot))
          return unless @envelope.converter_on?

          @next_step_dot = dot + dots_per_step + (@on ? DELAY_AFTER_NOTE_IN_DOTS : DELAY_AFTER_SILENCE_IN_DOTS)
          @high = false unless @on
          @on = true
          @running = true
          play(dot)
        end

        def turn_off(dot)
          return unless @on

          @on = false
          @mixer.play(@number, 0, dot)
        end

        def play(dot)
          @mixer.play(@number, @on && @high ? @envelope.volume : 0, dot)
        end

        def dots_per_step = (PERIOD_END - @period) * DOTS_PER_UNIT

        # Goes to where the wave would be, with nothing to hear on the way.
        def skip_steps(dot)
          steps = ((dot - @next_step_dot) / dots_per_step) + 1
          @step = (@step + steps) & STEP_MASK # glossary: low-bits
          @high = @wave[@step] == 1
          @next_step_dot += steps * dots_per_step
        end
      end
    end
  end
end
