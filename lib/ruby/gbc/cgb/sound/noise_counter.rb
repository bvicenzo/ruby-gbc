# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # Says when the shift register of the noise takes a step, on the Color. It has 14 bits, counts at the rate of the
        # divider, and goes on when the notes end. The shift says which of its bits the channel watches: when that bit
        # goes on, it is time for a step. So when a step comes depends on where the counter is, and a program that
        # changes the bit to watch may cause a step.
        #
        # We do not count one by one: we keep when the next count comes, and see how many there were when somebody asks.
        #
        # No document has this. It comes from https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR42,
        # GB_IO_NR43 and prepare_noise_start, for revision E, and SameSuite's `channel_4_*` judge it.
        class NoiseCounter
          BITS = Apu::Noise::FIRST_SHIFT_WITHOUT_STEPS
          MASK = (1 << BITS) - 1

          # Two counts take the lowest bit from off to on again, which is a step of the shift register.
          DOTS_BY_DIVIDER = Apu::Noise::DOTS_BY_DIVIDER.map { |dots| dots / 2 }.freeze

          # The counts come in the middle of blocks of 8 dots, which start when the sound is turned on. With a divider of
          # 0 they come there and at the start.
          DOTS_PER_BLOCK = 8
          MIDDLE_OF_BLOCK = 4
          LAST_PLACE = 6
          # The sound looks at what programs write once in so many dots.
          DOTS_PER_TICK = 2

          # How long the first count takes when the divider is 0.
          DOTS_WITH_NO_DIVIDER = 12
          DOTS_WITH_NO_DIVIDER_BETWEEN_COUNTS = 14
          DOTS_WITH_NO_DIVIDER_BETWEEN_COUNTS_AFTER_NOTE = 10
          DOTS_WITH_NO_DIVIDER_AFTER_NO_CONVERTER = 68
          BLOCKS_WITH_NO_DIVIDER_AFTER_COUNT = 8
          # Whole blocks until the first count when the divider is 1, by the place where the note starts. A block starts
          # at 0, which has rules of its own.
          BLOCKS_BY_PLACE_IN_NOTE = { 2 => 0, 4 => 1, 6 => 1 }.freeze
          BLOCKS_BY_PLACE_AFTER_NOTE = { 2 => 1, 4 => 1, 6 => 2 }.freeze

          def initialize(sequencer:)
            @sequencer = sequencer
            @value = 0
            @divider = 0
            @shift = 0
            @dots_per_count = DOTS_BY_DIVIDER.first
            @counting = false
            @counted_until = 0
            @last_count_dot = 0
            @next_count_dot = 0
            # Whether it counted since the last note started, and whether the converter had power then.
            @counted = false
            @had_converter = true
          end

          # Goes to where the counter is at a dot. When it is stopped, what is left until the next count stays.
          def run(dot)
            if !@counting
              @next_count_dot += dot - @counted_until
            elsif dot >= @next_count_dot
              counts = ((dot - @next_count_dot) / @dots_per_count) + 1
              count(counts)
              @last_count_dot = @next_count_dot + ((counts - 1) * @dots_per_count)
              @next_count_dot = @last_count_dot + @dots_per_count
              @counted = true
            end
            @counted_until = dot
          end

          # When the watched bit goes on, if nobody changes anything: at the half of what it and those under it count.
          def next_step_dot
            return NEVER if !@counting || @shift >= BITS

            half = 1 << @shift
            counts_before = (half - @value - 1) % (2 * half)

            @next_count_dot + (counts_before * @dots_per_count)
          end

          # A program changes the period. If that takes the watched bit from off to on, it calls the block.
          def change_period(divider:, shift:, dot:)
            goes_on = goes_on_with?(shift)
            @divider = divider
            @shift = shift
            @dots_per_count = DOTS_BY_DIVIDER[divider]
            @next_count_dot = dot + dots_after_count(dot) if @last_count_dot == dot

            yield if goes_on
          end

          # The converter lost its power during a note. With a divider of 0 the counter goes on.
          def stop(dot)
            return if @divider.zero?

            count(1) if @next_count_dot - dot <= DOTS_BY_DIVIDER.first
            @counting = false
          end

          # Whether a note that starts now, during another, finds the shift register in a state of its own.
          def late?(dot) = @divider.zero? && place_in_block(dot) == LAST_PLACE

          # A note starts, during another one or not. The value stays, and only when the next count comes is new. If a
          # count comes with the start, and takes the watched bit from off to on, it calls the block.
          def start(dot, playing:, converter_on:, &)
            place = place_in_block(dot)
            dots_left = @next_count_dot - dot
            with_count = playing && place.zero? && dots_left == DOTS_BY_DIVIDER.first
            count(1) if @divider > 1 && dots_left == DOTS_PER_TICK
            wait = dots_to_first_count(place, playing:, converter_on:, with_count:)
            count_at_start(&) if with_count && @divider == 1

            @next_count_dot = dot + wait
            @counted = place == MIDDLE_OF_BLOCK
            @counting = true
            @had_converter = converter_on
          end

          private

          def count(counts)
            @value = (@value + counts) & MASK # glossary: low-bits
          end

          def count_at_start
            was_off = @value[@shift].zero?
            count(1)
            yield if was_off && @value[@shift] == 1
          end

          # After a change back to the normal speed, the CPU may look between two ticks. The one before counts then. No
          # document says what the hardware does.
          def place_in_block(dot)
            dots = @sequencer.dots_on(dot) % DOTS_PER_BLOCK

            dots - (dots % DOTS_PER_TICK)
          end

          # The highest bit of the shift changes before the others, so for a moment the channel watches a third bit.
          def goes_on_with?(shift)
            return false if shift == @shift

            highest_bit = Bits.keep_bits(shift, Bits::BIT_3)
            between = @value[Bits.replace_bits(@shift, Bits::BIT_3, highest_bit)]
            return between == 1 || @value[shift] == 1 if @value[@shift].zero?

            @value[shift] == 1 && between.zero? && highest_bit.zero?
          end

          # A period that comes with a count is used at once.
          def dots_after_count(dot)
            return @dots_per_count if @divider.zero?

            @dots_per_count + dots_to_middle(place_in_block(dot))
          end

          def dots_to_middle(place) = (MIDDLE_OF_BLOCK - place) % DOTS_PER_BLOCK

          # The first count comes in the middle of a block, after a block for each unit of the divider. The two lowest
          # dividers have exceptions, which SameBoy found with test ROMs. Nobody knows what in the hardware makes them.
          def dots_to_first_count(place, playing:, converter_on:, with_count:)
            return dots_with_no_divider(place, playing:) if @divider.zero? && !with_count

            blocks = blocks_to_first_count(place, playing:, converter_on:, with_count:)

            (blocks * DOTS_PER_BLOCK) + dots_to_middle(0) + (-place % DOTS_PER_BLOCK)
          end

          def blocks_to_first_count(place, playing:, converter_on:, with_count:)
            return BLOCKS_WITH_NO_DIVIDER_AFTER_COUNT if @divider.zero?
            return @divider + (place.zero? && !converter_on ? 1 : 0) if @divider > 1
            return blocks_from_start_of_block(playing:, with_count:) if place.zero?

            (playing ? BLOCKS_BY_PLACE_IN_NOTE : BLOCKS_BY_PLACE_AFTER_NOTE).fetch(place)
          end

          def blocks_from_start_of_block(playing:, with_count:)
            on_time = playing ? @shift.zero? : @counting

            (on_time ? 1 : 2) - (with_count && !@counted ? 1 : 0)
          end

          def dots_with_no_divider(place, playing:)
            return dots_with_no_divider_between_counts unless (place % MIDDLE_OF_BLOCK).zero?
            return DOTS_WITH_NO_DIVIDER unless place.zero? && @counting && !playing && !@had_converter

            DOTS_WITH_NO_DIVIDER_AFTER_NO_CONVERTER
          end

          def dots_with_no_divider_between_counts
            @counting ? DOTS_WITH_NO_DIVIDER_BETWEEN_COUNTS_AFTER_NOTE : DOTS_WITH_NO_DIVIDER_BETWEEN_COUNTS
          end
        end
      end
    end
  end
end
