# frozen_string_literal: true

module Ruby
  module Gbc
    # The timer, which interrupts the CPU each time that it fills up
    # (https://gbdev.io/pandocs/Timer_and_Divider_Registers.html). It watches one bit of the system counter, and goes up
    # each time that the bit goes from 1 to 0: a falling edge. It does nothing while the time passes: it knows the count
    # at some moment, and computes the edges since then when somebody looks.
    #
    # The two machine cycles around an overflow are special
    # (https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html#timer-overflow-behavior). In the first the count is 0. In
    # the second, the reload, it takes the value of TMA, and the interrupt is requested.
    class Timer
      COUNTER = 0xFF05
      MODULO = 0xFF06
      CONTROL = 0xFF07
      ADDRESSES = [COUNTER, MODULO, CONTROL].freeze

      # The bits of TAC: the timer is on, and which of the rates it has.
      ENABLE = Bits::BIT_2
      CLOCK_SELECT_MASK = 0b0000_0011
      # The others read 1 (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      UNUSED_CONTROL_BITS = 0b1111_1000
      # How far the system counter goes between two ticks, in which the count goes up, by the number in the clock select.
      VALUES_PER_TICK = [1024, 16, 64, 256].freeze

      # The first value that does not fit in TIMA.
      OVERFLOW = 256
      RELOAD_DELAY = Bus::DOTS_PER_MACHINE_CYCLE
      RELOAD_DELAY_AT_DOUBLE_SPEED = Bus::DOTS_PER_MACHINE_CYCLE_AT_DOUBLE_SPEED
      # How far the system counter still goes, for some of the rates, before a change of speed takes it back to 0.
      VALUES_BEFORE_SPEED_CHANGE = 4

      # When the timer has to catch up for the CPU to be interrupted in time, in dots of the clock.
      attr_reader :deadline

      # `clock` answers `elapsed_dots`.
      def initialize(clock:, system_counter:, interrupts:)
        @clock = clock
        @system_counter = system_counter
        @interrupts = interrupts
        @modulo = 0
        @reload_delay = RELOAD_DELAY
        @last_reload = -RELOAD_DELAY
        choose_rate(0)
        count_from(0, since: system_counter.value)
      end

      def read(address)
        catch_up

        case address
        when COUNTER then count_at(@system_counter.value)
        when MODULO then @modulo
        else @control | UNUSED_CONTROL_BITS # glossary: bits-on
        end
      end

      def write(address, value)
        catch_up

        case address
        when COUNTER then write_counter(value)
        when MODULO then write_modulo(value)
        else write_control(value)
        end
      end

      # Reloads the count, if its time has come by some dot.
      def catch_up(dot = @clock.elapsed_dots)
        reload while dot >= @deadline
      end

      # A program took the system counter back to 0, from the value given. The bit that the timer watches went off too.
      def counter_reset(last_value)
        count = count_at(last_value)

        resume_counting(count, since: 0, edge: signal_at?(last_value))
      end

      # The counter went back to 0, as when a program resets it, and has the speed of the CPU from now on. For the bits
      # of the three fast rates it went on for a little more before that, which is enough for one tick at most. No
      # document says so: Gambatte's core does it
      # (https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/tima.cpp, `speedChange`),
      # and its 43 ROMs that read DIV or TIMA after a change of speed agree.
      def speed_changed(last_value, double:)
        @reload_delay = double ? RELOAD_DELAY_AT_DOUBLE_SPEED : RELOAD_DELAY
        ticked = signal_at?(last_value) || (fast? && signal_at?(last_value + VALUES_BEFORE_SPEED_CHANGE))

        resume_counting(count_at(last_value), since: 0, edge: ticked)
      end

      private

      def reload
        @last_reload = @deadline
        count_from(@modulo, since: @system_counter.value_at(@deadline))
        @interrupts.request(InterruptController::TIMER)
      end

      # In the machine cycle of the overflow, this also gives up the reload. In that of the reload, TMA wins.
      def write_counter(value)
        count_from(value, since: @system_counter.value) unless reloading?
      end

      def write_modulo(value)
        @modulo = value
        count_from(value, since: @system_counter.value) if reloading?
      end

      # What the timer watches is the bit and the switch together, so turning it off, or choosing a bit that is off, may
      # be a falling edge. This is the circuit of the DMG, and the Color has
      # the same: Pan Docs says that it is another, but Gambatte's `tima` ROMs do not agree (plan 25, decision 5)
      # (https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html#relation-between-timer-and-divider-register).
      def write_control(value)
        counter_value = @system_counter.value
        count = count_at(counter_value)
        signal_before = signal_at?(counter_value)
        choose_rate(value & (ENABLE | CLOCK_SELECT_MASK))

        resume_counting(count, since: counter_value, edge: signal_before && !signal_at?(counter_value))
      end

      def choose_rate(control)
        @control = control
        @running = (control & ENABLE) != 0 # glossary: flag-set
        @values_per_tick = VALUES_PER_TICK[control & CLOCK_SELECT_MASK]
      end

      def fast? = @values_per_tick != VALUES_PER_TICK.first

      # Whether the timer is on, and the bit that it watches too: the bit is on in the second half of each period.
      def signal_at?(counter_value)
        @running && (counter_value & (@values_per_tick / 2)) != 0 # glossary: flag-set
      end

      # Never more than 255 but in the machine cycle of the overflow.
      def count_at(counter_value)
        return @count unless @running

        ticks = (counter_value / @values_per_tick) - (@counted_until / @values_per_tick)
        Bits.wrap_to_byte(@count + ticks)
      end

      # Goes on after a write to DIV or TAC, which may have been an edge, and which does not stop a reload.
      def resume_counting(count, since:, edge:)
        return count_until_reload(count, since:, deadline: @deadline) if overflowing?

        count += 1 if edge
        return count_from(count, since:) if count < OVERFLOW

        count_until_reload(0, since:, deadline: @clock.elapsed_dots + @reload_delay)
      end

      def count_until_reload(count, since:, deadline:)
        @count = count
        @counted_until = since
        move_deadline(deadline)
      end

      # Sets the count that goes with a value of the system counter, and finds when it will overflow.
      def count_from(count, since:)
        @count = count
        @counted_until = since
        move_deadline(@running ? reload_after(count, since) : NEVER)
      end

      def move_deadline(dot)
        @deadline = dot
        @interrupts.deadline_changed
      end

      def reload_after(count, counter_value)
        ticks_until_overflow = OVERFLOW - count
        overflow_value = ((counter_value / @values_per_tick) + ticks_until_overflow) * @values_per_tick

        [@system_counter.dot_of(overflow_value) + @reload_delay, NEVER].min
      end

      def overflowing? = @clock.elapsed_dots >= @deadline - @reload_delay

      def reloading? = @clock.elapsed_dots - @last_reload < @reload_delay
    end
  end
end
