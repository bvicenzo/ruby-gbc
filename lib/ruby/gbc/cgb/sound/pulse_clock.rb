# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # When the steps of the wave of a pulse come, on the Color. A counter goes from the period up to 2048, once in 4
        # dots, and there the wave takes a step and the counter takes the period again. We do not count: we keep when a
        # step began and when it ends.
        #
        # What is not as on the DMG comes from https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR13 and
        # GB_IO_NR14, for revisions D and E. SameSuite's `channel_1_*` and `channel_2_*` judge it.
        module PulseClock
          # The highest bit of the counter is on from 1024 on. That is so in the last 1024 of its units.
          HIGHEST_BIT = 1024
          DOTS_WITH_HIGHEST_BIT = HIGHEST_BIT * Apu::Pulse::DOTS_PER_UNIT

          HIGHEST_PERIOD = Apu::Pitch::PERIOD_END - 1
          MORE_DOTS_FOR_HIGHEST_PERIOD = 4

          # Going from a period of $700 or more to a lower one, so soon after a step, undoes the step.
          HIGHEST_PART = 0b0111
          DOTS_TO_UNDO_STEP = 2

          private

          def reset
            @changed_step_start = 0
            @changed_step_end = 0
            # When the first step of the note comes, after the wait.
            @first_step_dot = 0
            # Whether the counter had its highest bit on when the last note ended.
            @highest_bit_on = false
            super
          end

          def new_envelope = Envelope.new

          # When the step that plays began. If the period changed since then, the step still has the length of before.
          def step_start
            @next_step_dot == @changed_step_end ? @changed_step_start : @next_step_dot - @dots_per_step
          end

          # A step that begins at the same dot takes the new period already.
          def change_period(period, dot)
            start = step_start if @dots_per_step
            @period_before = @period
            super
            return @next_step_dot = dot + @dots_per_step if @on && start == dot && dot >= @first_step_dot

            @changed_step_start = start || 0
            @changed_step_end = @next_step_dot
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
            delay = @on ? Apu::Pulse::DELAY_AFTER_NOTE_IN_DOTS : Apu::Pulse::DELAY_AFTER_SILENCE_IN_DOTS
            delay += MORE_DOTS_FOR_HIGHEST_PERIOD if waits_for_highest_period?(dot)
            move_wave(1) if @period < HIGHEST_BIT && highest_bit_goes_off?(dot)
            @high = false unless @on

            wait_until(dot + @sequencer.dots_to_alignment(dot) + delay)
            @running = true
          end

          def highest_bit_goes_off?(dot)
            return @highest_bit_on unless @on

            step_start != dot && highest_bit_on?(dot)
          end

          def highest_bit_on?(dot) = @next_step_dot - [dot, step_start].max <= DOTS_WITH_HIGHEST_BIT

          def waits_for_highest_period?(dot)
            @on && dot < @first_step_dot && @period == HIGHEST_PERIOD && @period_before != HIGHEST_PERIOD
          end

          def wait_until(start)
            @next_step_dot = start + @dots_per_step
            @first_step_dot = @next_step_dot
            @changed_step_start = start
            @changed_step_end = @next_step_dot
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
            @highest_bit_on = highest_bit_on?(dot) if @on
            @running = false
          end
        end
      end
    end
  end
end
