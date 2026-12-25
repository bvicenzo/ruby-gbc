# frozen_string_literal: true

module Ruby
  module Gbc
    # The counter that goes up since the console was turned on, at every dot or, at double speed, twice in each
    # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 5.1), and that the timer and the serial
    # port watch (https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html, which counts the same in machine cycles).
    # Programs see its high byte, in the register DIV, and can only take it back to 0. It is not stored: it is the
    # clock, seen from the last time that it was 0.
    class SystemCounter
      DIVIDER = 0xFF04
      ADDRESSES = [DIVIDER].freeze

      # It follows the clock of the CPU (https://gbdev.io/pandocs/Timer_and_Divider_Registers.html#ff04--div-divider-register).
      VALUES_PER_DOT = 1
      VALUES_PER_DOT_AT_DOUBLE_SPEED = 2

      # `clock` answers `elapsed_dots`. `start` is the value of the counter when the clock was at 0.
      def initialize(clock:, start: 0)
        @clock = clock
        # The counter had this value at this dot, and since then nothing but time has changed it.
        @known_value = start
        @known_dot = 0
        @values_per_dot = VALUES_PER_DOT
        @held = false
        @devices = []
      end

      # Tells which device watches the counter. When a program resets it, the device receives `catch_up` just before,
      # and then `counter_reset` with the value that the counter had.
      def attach(device)
        @devices << device
      end

      # On the hardware it has 16 bits. Here it goes on, because whoever counts the edges of a bit between two values
      # would have to notice the wrap.
      def value = value_at(@clock.elapsed_dots)

      # The value at a dot since the last time that it was 0.
      def value_at(dot) = @held ? 0 : @known_value + ((dot - @known_dot) * @values_per_dot)

      # When the counter has a value, if nobody resets it. A counter that is held never gets there.
      def dot_of(value) = @held ? NEVER : @known_dot - ((@known_value - value) / @values_per_dot)

      def read(_address)
        Bits.wrap_to_byte(value >> 8) # glossary: high-byte
      end

      # Whatever a program writes, the counter goes back to 0.
      def write(_address, _value) = restart(held: false)

      # `STOP` takes the counter back to 0 and keeps it there, and with it the devices that watch it
      # (https://gbdev.io/pandocs/Timer_and_Divider_Registers.html#ff04--div-divider-register).
      def hold
        restart(held: true) unless @held
      end

      # The console woke up, and the counter goes on from 0.
      def release
        restart(held: false) if @held
      end

      # The CPU changes its speed, and the counter goes with it: at double speed it goes up twice in each dot. It goes
      # back to 0 after what the block does, which lets some dots pass. Each device receives `speed_changed`, with the
      # value that the counter had before the block.
      def change_speed(double:)
        @devices.each(&:catch_up)
        last_value = value
        yield
        go_back_to_zero
        @values_per_dot = double ? VALUES_PER_DOT_AT_DOUBLE_SPEED : VALUES_PER_DOT
        @devices.each { |device| device.speed_changed(last_value, double:) }
      end

      private

      def restart(held:)
        @devices.each(&:catch_up)
        last_value = value
        go_back_to_zero
        @held = held
        @devices.each { |device| device.counter_reset(last_value) }
      end

      def go_back_to_zero
        @known_value = 0
        @known_dot = @clock.elapsed_dots
      end
    end
  end
end
