# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # Slides the pitch of the first channel, up or down
      # (https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1). At each step it adds a part of the
      # period to the period, or takes it.
      #
      # The hardware has the sum ready before the step that uses it. It keeps a copy of the period, its shadow, and the
      # part, which is the period moved some places to the right. Moving takes time, one place after the other, and only
      # when it ends does the hardware see whether the sum is too high, which silences the channel. No document has these
      # times. They are those of SameBoy (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c,
      # trigger_sweep_calculation, sweep_calculation_done and GB_IO_NR14), and SameSuite's `channel_1_sweep*` and
      # Gambatte's `ch1_init_reset_sweep_counter_timing*` judge them.
      class Sweep
        # The bits of the register: how many ticks there are in a step, the direction, and how many places the period
        # moves to be the part.
        PACE_SHIFT = 4
        PACE_MASK = 0b0111
        DOWNWARDS = Bits::BIT_3
        SHIFT_MASK = 0b0000_0111

        HIGHEST_PERIOD = 0x7FF
        # After 0 the ticks left go to 7 again. So a pace of 0 counts as 8
        # (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        TICKS_MASK = 8 - 1

        # How long it takes to have the part, without the places and for each of them.
        DOTS_TO_START = 6
        DOTS_PER_PLACE = 4
        # A note that starts after a silence waits longer.
        MORE_DOTS_AFTER_SILENCE = 4
        # After a note starts, the period does not get here for so long.
        DOTS_WITHOUT_PERIOD = 2

        # When the hardware sees whether the sum is too high. It is `NEVER` when no part is on its way.
        attr_reader :check_dot

        def initialize(sequencer:)
          @sequencer = sequencer
          @overflowed = false
          @ticks_left = TICKS_MASK
          @shadow = 0
          @part = 0
          # The part that was seen last. When it goes down, it is what to add to go down.
          @checked_part = 0
          @check_dot = NEVER
          @period_dot = 0
          # What was left of the way when a program stopped it, or `NEVER`.
          @dots_left = NEVER
          read_bits(0)
        end

        # Whether the period got too high, which silences the channel until the next note.
        def overflowed? = @overflowed

        # A program writes the register, at a dot. If it goes from down to up after a sum that went down, the sum is too
        # high (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior). When a tick moves the period, the block
        # gets the new one.
        def write(value, period, dot, &)
          was_downwards = @downwards
          read_bits(value)
          last_sum = sum(@checked_part, one_more: one_more_at_write?(was_downwards))
          @overflowed = true if !@downwards && last_sum > HIGHEST_PERIOD

          @shift.zero? ? stop(dot) : go_on(dot)
          take_step(period, dot, &)
        end

        # A new note, with the period that the program chose. A tick that is about to come does not count.
        def trigger(period, dot, after_silence:)
          @overflowed = false
          @shadow = 0
          @checked_part = 0
          @part = @shift.zero? ? 0 : period >> @shift
          aligned_dot = dot + @sequencer.dots_to_alignment(dot)
          @period_dot = aligned_dot + self.class::DOTS_WITHOUT_PERIOD
          start(aligned_dot + (after_silence ? MORE_DOTS_AFTER_SILENCE : 0)) if @shift.positive?
          @ticks_left = @pace
          @ticks_left += 1 if @sequencer.before_sweep_tick?(dot)
        end

        # One of the 128 ticks in each second. When it moves the period, the block gets the new one.
        def tick(period, dot, &)
          @ticks_left = (@ticks_left - 1) & TICKS_MASK # glossary: low-bits
          take_step(period, dot, &)
        end

        # The part is ready, and the sum is seen.
        def check(period)
          @shadow = period if @check_dot >= @period_dot
          @check_dot = NEVER
          @part ^= HIGHEST_PERIOD if @downwards # glossary: flip-bits
          @checked_part = @part
          @overflowed = true if !@downwards && sum(@part, one_more: false) > HIGHEST_PERIOD
        end

        private

        def read_bits(value)
          @pace = (value >> PACE_SHIFT) & PACE_MASK # glossary: bit-field
          @downwards = (value & DOWNWARDS) != 0 # glossary: flag-set
          @shift = value & SHIFT_MASK # glossary: low-bits
        end

        # The hardware can only add. To take the part it adds the part with every bit the other way round, and 1. In 11
        # bits that is the same: 100 - 1 is 100 + 2046 + 1 without the 2048.
        def sum(part, one_more:) = @shadow + part + (one_more ? 1 : 0)

        # The DMG adds the 1 whatever the direction was (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c,
        # GB_IO_NR10).
        def one_more_at_write?(_was_downwards) = true

        def take_step(period, dot)
          return if @pace.zero? || !@ticks_left.zero?

          @ticks_left = @pace
          if @shift.positive?
            period = sum(@part, one_more: @downwards) & HIGHEST_PERIOD # glossary: low-bits
            yield period
          end
          @part = period >> @shift if dot >= @period_dot
          start(dot - @sequencer.dots_to_alignment(dot))
        end

        def start(dot)
          @check_dot = dot + DOTS_TO_START + (@shift * DOTS_PER_PLACE)
          @without_places = @shift.zero?
          @dots_left = NEVER
        end

        # With no place to move, the part waits on its way, unless it started like that.
        def stop(dot)
          return if @check_dot == NEVER || @without_places

          @dots_left = @check_dot - dot
          @check_dot = NEVER
        end

        def go_on(dot)
          return if @dots_left == NEVER

          @check_dot = dot + @dots_left
          @dots_left = NEVER
        end
      end
    end
  end
end
