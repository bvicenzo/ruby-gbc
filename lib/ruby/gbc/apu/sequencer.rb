# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # The clock of what changes slowly in a note: the length, the volume and the pitch. It takes a step each time that
      # the bit 4 of DIV goes from 1 to 0, which is 512 times a second
      # (https://gbdev.io/pandocs/Audio_details.html#div-apu). Not every step has something to do
      # (https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware#Frame_Sequencer):
      #
      #   step      0        1    2               3    4        5    6               7
      #   ticks of  length   -    length, sweep   -    length   -    length, sweep   envelope
      class Sequencer
        # DIV is the high byte of the system counter, so its bit 4 is the bit 12 there. It is on in the second half of
        # each period.
        WATCHED_BIT = 1 << 12

        STEPS = 8
        ENVELOPE_STEP = 7
        SWEEP_STEPS = [2, 6].freeze
        # It comes before the step 0 when the sound was turned on with the watched bit on
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, skip_div_event). It is odd, as the steps that do
        # not count lengths are.
        EMPTY_STEP = -1

        # A program that turns the sound on, or that starts the envelope and the sweep of a note, is only heard here a
        # machine cycle later. So a step that comes meanwhile was already taken. The length does not wait. The names of
        # these ROMs of Gambatte have what a DMG does: sound/ch2_late_reset_nr52_2b,
        # ch2_init_reset_env_counter_timing_10 and _11, ch1_init_reset_sweep_counter_timing_3 and _4, and, for the
        # length, ch2_init_reset_length_counter_timing_1 to _3.
        DELAY = Bus::DOTS_PER_MACHINE_CYCLE
        DELAY_AT_DOUBLE_SPEED = Bus::DOTS_PER_MACHINE_CYCLE_AT_DOUBLE_SPEED

        def self.length_step?(step) = step.even?
        def self.sweep_step?(step) = SWEEP_STEPS.include?(step)
        def self.envelope_step?(step) = step == ENVELOPE_STEP

        def initialize(system_counter:)
          @system_counter = system_counter
          @next_step = 0
          speed_changed(double: false)
        end

        # When DIV goes twice as fast, the next bit is the one that keeps the rate
        # (https://gbdev.io/pandocs/Audio_details.html#div-apu).
        def speed_changed(double:)
          @watched_bit = double ? 2 * WATCHED_BIT : WATCHED_BIT
          @values_per_step = 2 * @watched_bit
          @delay = double ? DELAY_AT_DOUBLE_SPEED : DELAY
        end

        # The sound was turned on, at a dot. A step that comes before it is heard does nothing either.
        def restart(dot)
          bit_on = watched_bit_on?(@system_counter.value_at(dot + @delay))

          @next_step = bit_on || step_is_due?(dot) ? EMPTY_STEP : 0
        end

        def skip_to(step)
          @next_step = step
        end

        # Whether a program that takes the counter from a value back to 0 makes it take a step.
        def watched_bit_on?(counter_value) = counter_value.anybits?(@watched_bit)

        # When the first step after a dot comes, if nobody resets the counter.
        def next_step_dot(dot)
          steps = @system_counter.value_at(dot) / @values_per_step

          @system_counter.dot_of((steps + 1) * @values_per_step)
        end

        # Takes a step, and gives its number.
        def advance
          step = @next_step
          @next_step = (step + 1) % STEPS

          step
        end

        # Whether the next step does not count lengths.
        def between_length_ticks? = !self.class.length_step?(@next_step)

        # Whether the first tick of the envelopes after a note starts does not count for it. It is so when no other step
        # comes before (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        def before_envelope_tick?(dot)
          self.class.envelope_step?(@next_step) || (step_is_due?(dot) && self.class.envelope_step?(@next_step + 1))
        end

        # The same, for the sweep.
        def before_sweep_tick?(dot) = step_is_due?(dot) && self.class.sweep_step?(@next_step)

        private

        def step_is_due?(dot) = next_step_dot(dot) <= dot + @delay
      end
    end
  end
end
