# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # A channel whose wave has only two levels, high and low
      # (https://gbdev.io/pandocs/Audio_details.html#pulse-channels-ch1-ch2). The wave has 8 steps, and the period says
      # how long each one lasts.
      class Pulse < ChannelWithEnvelope
        include Pitch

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

        # The period counts up once in 4 dots.
        DOTS_PER_UNIT = 4

        # What the first step of a note lasts beyond the others: after a silence, and when another note was playing
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, sample_countdown of GB_IO_NR14 and GB_IO_NR24).
        DELAY_AFTER_SILENCE_IN_DOTS = 8
        DELAY_AFTER_NOTE_IN_DOTS = 4

        # A write to one of its registers, at a dot. The channel has already run until then.
        def write(register, value, dot)
          case register
          when LENGTH then write_length(value)
          when ENVELOPE then write_envelope(value, dot)
          when PERIOD_LOW then write_period_low(value)
          when CONTROL then write_control(value, dot)
          end
        end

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

        private

        def reset
          super
          @wave = WAVES.first
          @period = 0
          @step = 0
          # Whether the wave goes on. In the DMG it does so after a note ends, until the converter loses its power
          # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, square_clock_active).
          @running = false
        end

        def write_length(value)
          @wave = WAVES[value >> DUTY_SHIFT] # glossary: bit-field
          @length.load(value)
        end

        def write_control(value, dot)
          write_period_high(value)
          super
        end

        # A note does not go back to the start of the wave. After a silence it is low until the next step.
        def start_note(dot)
          @next_step_dot = dot + dots_per_step + (@on ? DELAY_AFTER_NOTE_IN_DOTS : DELAY_AFTER_SILENCE_IN_DOTS)
          @high = false unless @on
          @running = true
        end

        def disconnect(dot)
          @running = false
          super
        end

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
