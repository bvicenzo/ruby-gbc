# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # Turns the changes of the level of the sound, each at some dot, into samples: the numbers that a sound card
      # takes, at a rate of its own. A sample is the mean of the level while it lasts, so nothing between two samples is
      # lost (plans/21-apu-pulses.md, decision 1).
      #
      # It keeps no level, only by how much each sample differs from the one before. A change in the middle of a sample
      # weighs in it by the part that is left, and the rest goes to the next. So a sound that stays still costs nothing,
      # and a change costs the same however long it lasts.
      class SampleBuffer
        # https://gbdev.io/pandocs/Rendering.html. It is a power of 2, so a division by it is a shift.
        TIME_WIDTH = 22
        DOTS_PER_SECOND = 1 << TIME_WIDTH
        PART_MASK = DOTS_PER_SECOND - 1
        # What most sound cards take.
        RATE = 48_000
        # How many samples there is room for: more than two frames.
        CAPACITY = 2_048
        # More places after those: for the sample that is not whole yet, and for the part of a change that goes to the
        # next one.
        UNFINISHED_SAMPLES = 2
        SIDES = 2
        BITS_PER_SAMPLE = 16

        def initialize(rate: RATE)
          @rate = rate
          @first_sample = 0
          @left_changes = Array.new(CAPACITY + UNFINISHED_SAMPLES, 0)
          @right_changes = Array.new(CAPACITY + UNFINISHED_SAMPLES, 0)
          @left_level = 0
          @right_level = 0
        end

        # The level of each side goes up by these numbers, or down, at a dot.
        def change(dot, left, right)
          time = dot * @rate
          sample = (time >> TIME_WIDTH) - @first_sample
          part_gone = time & PART_MASK # glossary: low-bits
          part_left = DOTS_PER_SECOND - part_gone

          @left_changes[sample] += left * part_left
          @left_changes[sample + 1] += left * part_gone
          @right_changes[sample] += right * part_left
          @right_changes[sample + 1] += right * part_gone
        end

        # How much of the sample that a dot is in comes after it, from 0 to 1.
        def part_left(dot)
          1 - (((dot * @rate) & PART_MASK) / DOTS_PER_SECOND.to_f) # glossary: low-bits
        end

        # The samples that are whole at a dot and that nobody took yet, each with its left and its right.
        def finish(dot)
          count = samples_until(dot)
          samples = Array.new(count * SIDES)
          position = 0
          while position < count
            samples[position * SIDES] = (@left_level += @left_changes[position]) >> TIME_WIDTH
            samples[(position * SIDES) + 1] = (@right_level += @right_changes[position]) >> TIME_WIDTH
            position += 1
          end
          forget(count)

          samples
        end

        # Without this, a console that runs and whose samples nobody takes would fill the buffer. Every change until a
        # dot was made, and the next ones come until another.
        def make_room(dot, next_dot)
          return if samples_until(next_dot) <= CAPACITY

          @left_level += @left_changes.sum
          @right_level += @right_changes.sum
          @left_changes.fill(0)
          @right_changes.fill(0)
          @first_sample = (dot * @rate) >> TIME_WIDTH
        end

        private

        def samples_until(dot) = ((dot * @rate) >> TIME_WIDTH) - @first_sample

        # The changes to samples that are not whole yet come to the start.
        def forget(count)
          move_to_start(@left_changes, count)
          move_to_start(@right_changes, count)
          @first_sample += count
        end

        def move_to_start(changes, count)
          unfinished = changes[count]
          next_one = changes[count + 1]
          changes.fill(0, 0, count + UNFINISHED_SAMPLES)
          changes[0] = unfinished
          changes[1] = next_one
        end
      end
    end
  end
end
