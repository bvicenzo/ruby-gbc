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
          when PERIOD_LOW then write_period_low(value, dot)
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
            @next_step_dot += @dots_per_step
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
          @step = 0
          @next_step_dot = 0
          @dots_per_step = 0
          # A step whose period changed after it began: when it did, and when it ends.
          @changed_step_start = 0
          @changed_step_end = 0
          # When the first step of the note comes, after the wait.
          @first_step_dot = 0
          # Whether the wave goes on. In the DMG it does so after a note ends, until the converter loses its power
          # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, square_clock_active).
          @running = false
          @period = 0
          change_period(0, 0)
        end

        # When the step that plays began. If the period changed since then, the step still has the length of before.
        def step_start
          @next_step_dot == @changed_step_end ? @changed_step_start : @next_step_dot - @dots_per_step
        end

        # The step that plays goes on as it was. One that begins at the same dot takes the new period already
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, just_reloaded).
        def change_period(period, dot)
          start = step_start
          super
          return @next_step_dot = dot + @dots_per_step if @running && start == dot && dot >= @first_step_dot

          @changed_step_start = start
          @changed_step_end = @next_step_dot
        end

        def write_length(value)
          @wave = WAVES[value >> DUTY_SHIFT] # glossary: bit-field
          @length.load(value)
        end

        # A note does not go back to the start of the wave. After a silence it is low until the next step.
        def start_note(dot)
          wait_until(dot + (@on ? DELAY_AFTER_NOTE_IN_DOTS : DELAY_AFTER_SILENCE_IN_DOTS))
          @high = false unless @on
          @running = true
        end

        def wait_until(start)
          @next_step_dot = start + @dots_per_step
          @first_step_dot = @next_step_dot
          @changed_step_start = start
          @changed_step_end = @next_step_dot
        end

        def disconnect(dot)
          @running = false
          super
        end

        # Goes to where the wave would be, with nothing to hear on the way.
        def skip_steps(dot)
          steps = ((dot - @next_step_dot) / @dots_per_step) + 1
          @step = (@step + steps) & STEP_MASK # glossary: low-bits
          @high = @wave[@step] == 1
          @next_step_dot += steps * @dots_per_step
        end
      end
    end
  end
end
