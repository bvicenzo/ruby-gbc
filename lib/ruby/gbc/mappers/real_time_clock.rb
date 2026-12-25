# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The clock of some cartridges with an MBC3, which a battery keeps going while the console is off
      # (https://gbdev.io/pandocs/MBC3.html#clock-counter-registers). It has five registers, and a copy of them. The
      # game reads the copy, which only changes when it asks: a clock that moved between two reads could show 10:00
      # when 10:59 becomes 11:00.
      #
      # It goes with the time of the game, and not with that of the computer, so that a run can be repeated. Who wants it
      # to follow the computer gives it the difference, with `pass`. It counts what passed only when somebody asks for
      # the time, which games do seldom: this is not a hot path.
      class RealTimeClock
        # The place of each register in the lists of this class, which is also the order in which the game chooses them.
        SECONDS = 0
        MINUTES = 1
        HOURS = 2
        DAYS = 3
        CONTROL = 4
        REGISTERS = 5

        # Those of CONTROL.
        NINTH_BIT_OF_DAYS = 0b0000_0001
        STOPPED = 0b0100_0000
        # The days went past the last that 9 bits can count, and started again. It stays until the game takes it away.
        DAYS_STARTED_AGAIN = 0b1000_0000

        # The bits that each register has. The others read 0 (rtc3test, Range tests, Valid bits:
        # https://github.com/aaaaaa123456789/rtc3test/blob/master/tests.md).
        BITS = [0b0011_1111, 0b0011_1111, 0b0001_1111, 0b1111_1111, 0b1100_0001].freeze
        # At which number the seconds, the minutes and the hours start again.
        LIMITS = [60, 60, 24].freeze
        DAYS_COUNTED = 2**9
        # What DAYS can count. The ninth bit, in CONTROL, is worth as many days.
        DAYS_IN_NINTH_BIT = 2**8

        # How many times the game wrote to it.
        attr_reader :times_set

        def initialize
          @registers = Array.new(REGISTERS, 0)
          @latched = Array.new(REGISTERS, 0)
          @last_dot = 0
          @dots_of_this_second = 0
          @ready_to_latch = false
          @times_set = 0
        end

        # Gives it the clock of the console, which answers `elapsed_dots`.
        def follow(console_clock)
          @console_clock = console_clock
          @last_dot = console_clock.elapsed_dots
        end

        # For how long the console has run, whether the game stopped this clock or not.
        def console_seconds = @console_clock.elapsed_dots / Bus::DOTS_PER_SECOND

        # The time now, and that of the copy: a number for each register.
        def registers
          catch_up
          @registers.dup
        end

        def latched = @latched.dup

        # What the game reads.
        def read(register) = @latched[register]

        # What the game writes goes to the clock, and not to the copy. A second starts when the seconds are written, and
        # only then (rtc3test, Sub-second writes).
        def write(register, value)
          catch_up
          @registers[register] = Bits.keep_bits(value, BITS[register])
          @times_set += 1
          @dots_of_this_second = 0 if register == SECONDS
        end

        # A write to the register that makes the copy. It takes a 0 and then a 1.
        def latch(value)
          copy_time if @ready_to_latch && value == 1
          @ready_to_latch = value.zero?
        end

        # Puts back what `registers` and `latched` gave.
        def restore(registers:, latched:)
          @registers = existing_bits(registers)
          @latched = existing_bits(latched)
        end

        # Makes so many seconds pass at once, unless the game stopped the clock.
        def pass(seconds)
          return if stopped?

          minutes = count(SECONDS, seconds)
          hours = count(MINUTES, minutes)
          count_days(count(HOURS, hours))
        end

        private

        def catch_up
          dot = @console_clock.elapsed_dots
          dots = dot - @last_dot
          @last_dot = dot
          return if stopped?

          seconds, @dots_of_this_second = (@dots_of_this_second + dots).divmod(Bus::DOTS_PER_SECOND)
          pass(seconds)
        end

        def stopped? = @registers[CONTROL].anybits?(STOPPED)

        def copy_time
          @latched = registers
        end

        def existing_bits(numbers) = numbers.zip(BITS).map { |number, mask| Bits.keep_bits(number, mask) }

        # Counts in a register, and gives how many times it started again, which is what the next one counts.
        #
        # A game may write 60 to 63 in the seconds, which no clock shows. It goes on from there to the end of its bits,
        # and then to 0, and the minutes do not notice (rtc3test, Range tests, Invalid rollovers). So those numbers are
        # taken as -4 to -1.
        def count(register, amount)
          limit = LIMITS[register]
          size = BITS[register] + 1
          before = @registers[register]
          total = (before < limit ? before : before - size) + amount
          times, value = total.negative? ? [0, total + size] : total.divmod(limit)
          @registers[register] = value
          times
        end

        def count_days(amount)
          days_before = @registers[DAYS]
          days_before += DAYS_IN_NINTH_BIT if @registers[CONTROL].anybits?(NINTH_BIT_OF_DAYS)
          times, days = (days_before + amount).divmod(DAYS_COUNTED)
          @registers[DAYS] = Bits.wrap_to_byte(days)
          change_control(NINTH_BIT_OF_DAYS, days < DAYS_IN_NINTH_BIT ? 0 : NINTH_BIT_OF_DAYS)
          change_control(DAYS_STARTED_AGAIN, DAYS_STARTED_AGAIN) if times.positive?
        end

        def change_control(mask, part)
          @registers[CONTROL] = Bits.replace_bits(@registers[CONTROL], mask, part)
        end
      end
    end
  end
end
