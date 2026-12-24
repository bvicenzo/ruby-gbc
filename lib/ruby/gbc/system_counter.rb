# frozen_string_literal: true

module Ruby
  module Gbc
    # The counter that goes up at every dot since the console was turned on
    # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 5.1), and that the timer and the serial
    # port watch (https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html, which counts the same in machine cycles).
    # Programs see its high byte, in the register DIV, and can only take it back to 0. It is not stored: it is the
    # clock, seen from the last time that it was 0.
    class SystemCounter
      DIVIDER = 0xFF04
      ADDRESSES = [DIVIDER].freeze

      # `clock` answers `elapsed_dots`. `start` is the value of the counter when the clock was at 0.
      def initialize(clock:, start: 0)
        @clock = clock
        @zero_dot = -start
        @devices = []
      end

      # Tells which device watches the counter. When a program resets it, the device receives `catch_up` just before,
      # and then `counter_reset` with the value that the counter had.
      def attach(device)
        @devices << device
      end

      # On the hardware it has 16 bits. Here it goes on, because whoever counts the edges of a bit between two values
      # would have to notice the wrap.
      def value = @clock.elapsed_dots - @zero_dot

      # When the counter has a value, if nobody resets it.
      def dot_of(value) = @zero_dot + value

      def read(_address)
        Bits.wrap_to_byte(value >> 8) # glossary: high-byte
      end

      # Whatever a program writes, the counter goes back to 0.
      def write(_address, _value) = reset

      # `STOP` does it too.
      def reset
        @devices.each(&:catch_up)
        last_value = value
        @zero_dot = @clock.elapsed_dots
        @devices.each { |device| device.counter_reset(last_value) }
      end
    end
  end
end
