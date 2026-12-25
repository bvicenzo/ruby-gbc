# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # When the steps of the wave of a pulse come, on the Color. A counter goes from the period up to 2048, once in 4
        # dots, and there the wave takes a step and the counter takes the period again. We do not count: we keep when a
        # step began and when it ends.
        #
        # What is not as on the DMG comes from https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR14, for
        # revisions D and E. SameSuite's `channel_1_*` and `channel_2_*` judge it.
        module PulseClock
          # The highest bit of the counter is on from 1024 on. That is so in the last 1024 of its units.
          HIGHEST_BIT = 1024
          DOTS_WITH_HIGHEST_BIT = HIGHEST_BIT * Apu::Pulse::DOTS_PER_UNIT
          # A note that starts during another finds the counter a little ahead, and more so while the first step of the
          # other waits.
          DOTS_AHEAD_IN_NOTE = 2
          DOTS_AHEAD_IN_WAIT = 4

          HIGHEST_PERIOD = Apu::Pitch::PERIOD_END - 1
          MORE_DOTS_FOR_HIGHEST_PERIOD = 4

          # Going from a period of $700 or more to a lower one, so soon after a step, undoes the step.
          HIGHEST_PART = 0b0111
          DOTS_TO_UNDO_STEP = 2

          private

          def reset
            super
            # Whether the counter had its highest bit on when the last note ended.
            @highest_bit_on = false
            # Whether the wave did not move since the last silence, up to the start of this note.
            @still = false
          end

          def new_envelope = Envelope.new

          def change_period(period, _dot)
            @period_before = @period
            super
          end

          def write_control(value, dot)
            high_part = value & Apu::Pitch::PERIOD_HIGH_MASK # glossary: low-bits
            triggered = (value & Apu::Channel::TRIGGER) != 0 # glossary: flag-set
            undo_step(dot) if @on && !triggered && @period >> 8 == HIGHEST_PART && high_part != HIGHEST_PART
            super
          end

          def undo_step(dot)
            return if dot < @first_step_dot || dot - step_start > DOTS_TO_UNDO_STEP

            move_wave(-1)
          end

          def move_wave(steps)
            @step = (@step + steps) & Apu::Pulse::STEP_MASK # glossary: low-bits
            @high = @wave[@step] == 1
          end

          # The first step waits for the next block of 4 dots. The counter takes the period, and if its highest bit goes
          # from on to off then, the wave takes a step.
          def start_note(dot)
            moves = @period < HIGHEST_BIT && highest_bit_goes_off?(dot)
            @still = !moves && (!@on || (@still && dot < @first_step_dot))
            move_wave(1) if moves
            more_dots = waits_for_highest_period? ? MORE_DOTS_FOR_HIGHEST_PERIOD : 0

            super(dot + @sequencer.dots_to_alignment(dot) + more_dots)
          end

          def highest_bit_goes_off?(dot)
            return @highest_bit_on unless @on
            return @next_step_dot - step_start <= DOTS_WITH_HIGHEST_BIT + DOTS_AHEAD_IN_WAIT if waiting?(dot)

            step_start != dot && @next_step_dot - dot <= DOTS_WITH_HIGHEST_BIT + DOTS_AHEAD_IN_NOTE
          end

          # Whether the counter is still at the period, because the first step of the note waits for its start.
          def waiting?(dot) = dot < @first_step_dot && dot <= step_start

          def waits_for_highest_period?
            @on && @still && @period == HIGHEST_PERIOD && @period_before != HIGHEST_PERIOD
          end

          # After a silence the wave is low until the next step. If it took a step, that is heard as soon as something
          # else changes.
          def trigger(dot)
            silent = !@on
            step_before = @step
            super
            @high = @wave[@step] == 1 if silent && @step != step_before
          end

          def turn_off(dot)
            stop_counter(dot)
            super
          end

          def disconnect(dot)
            stop_counter(dot)
            super
          end

          # The wave stops with the note. On the DMG it goes on.
          def stop_counter(dot)
            @highest_bit_on = @next_step_dot - [dot, step_start].max <= DOTS_WITH_HIGHEST_BIT if @on
            @running = false
          end
        end
      end
    end
  end
end
