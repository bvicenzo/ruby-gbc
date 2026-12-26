# frozen_string_literal: true

module Ruby
  module Gbc
    # The port of the link cable, which exchanges one byte at a time with another console, bit by bit
    # (https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html). It does nothing while the bits move: it knows
    # when the transfer started, and computes the rest from the clock when somebody looks.
    class Serial
      DATA = 0xFF01
      CONTROL = 0xFF02
      ADDRESSES = [DATA, CONTROL].freeze

      # The bits of SC: a transfer was asked for or is running, and this console gives the clock.
      TRANSFER_ENABLE = Bits::BIT_7
      CLOCK_SELECT = Bits::BIT_0
      # The clock of this console is the fast one, which only the Color has.
      CLOCK_SPEED = Bits::BIT_1

      BITS_PER_BYTE = 8
      # The clock of the port changes when a bit of the system counter goes from 1 to 0, a falling edge: the bit 7,
      # every 256 values. It takes two to move a bit, 512, which at normal speed makes the 8192 bits a second of the
      # documentation.
      VALUES_PER_EDGE = 256
      # The fast clock moves 262 144 bits a second, 32 times as many
      # (https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html#internal-clock).
      VALUES_PER_FAST_EDGE = 8
      EDGES_PER_BIT = 2
      EDGES_PER_TRANSFER = BITS_PER_BYTE * EDGES_PER_BIT

      # The end of a cable with no console, whose wire reads 1.
      class NothingConnected
        def exchange(_byte) = 0xFF
      end

      # When the port has to catch up for the CPU to be interrupted in time, in dots of the clock.
      attr_reader :deadline

      # `clock` answers `elapsed_dots`. `link` is what is at the other end of the cable: `exchange` takes the byte that
      # this console sends, and gives the one that it receives. `model` says which bits SC has, and which of them
      # are on when the console starts.
      def initialize(clock:, system_counter:, interrupts:, link: NothingConnected.new, model: Dmg)
        @clock = clock
        @system_counter = system_counter
        @interrupts = interrupts
        @link = link
        @data = 0
        @received = 0
        self.model = model
        @deadline = NEVER
      end

      # The console is of this model from now on, and SC is as its boot ROM leaves it. It is for a port at rest.
      def model=(model)
        @control_bits = model::SERIAL_CONTROL_BITS
        # They read 1 (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
        @unused_control_bits = Bits::BYTE_MASK & ~@control_bits
        choose_clock(model::SERIAL_CONTROL_AFTER_BOOT)
      end

      def read(address)
        catch_up

        address == DATA ? data_now : @control | @unused_control_bits # glossary: bits-on
      end

      # What a write to SB does in the middle of a transfer is not documented. Here it takes the place of the byte that
      # was being sent.
      def write(address, value)
        catch_up

        address == DATA ? @data = value : write_control(value)
      end

      # Ends the transfer whose time has come by some dot.
      def catch_up(dot = @clock.elapsed_dots)
        return if dot < @deadline

        @data = @received
        @control &= ~TRANSFER_ENABLE # glossary: bits-off
        move_deadline(NEVER)
        @interrupts.request(InterruptController::SERIAL)
      end

      # A program took the system counter back to 0, from the value given, and so turned off the bit that the port
      # watches.
      def counter_reset(last_value)
        return unless transferring?

        edges = edges_at(last_value)
        edges += 1 if last_value.anybits?(@values_per_edge / 2)
        count_from(edges, since: 0)
      end

      # It counts in values of the system counter, so its speed changes with that of the counter.
      def speed_changed(last_value, **) = counter_reset(last_value)

      private

      # Any write ends the transfer that was running, and leaves in SB the bits that had moved. SameBoy also counts from
      # zero again, but a write in the second half of a bit moves that bit first
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, GB_IO_SC). No test ROM that we found judges it.
      def write_control(value)
        @data = data_now
        choose_clock(value & @control_bits)
        move_deadline(NEVER)
        start_transfer if transferring?
      end

      def choose_clock(control)
        @control = control
        @values_per_edge = control.anybits?(CLOCK_SPEED) ? VALUES_PER_FAST_EDGE : VALUES_PER_EDGE
      end

      # With the clock of the other console, the transfer waits for it.
      def transferring? = @control.allbits?(TRANSFER_ENABLE | CLOCK_SELECT)

      def start_transfer
        @received = @link.exchange(@data)
        count_from(0, since: @system_counter.value)
      end

      # Sets the count of edges that goes with a value of the system counter, and finds when the last will come.
      def count_from(edges, since:)
        @edges = edges
        @counted_until = since
        last_edge = (since / @values_per_edge) + EDGES_PER_TRANSFER - edges
        move_deadline(@system_counter.dot_of(last_edge * @values_per_edge))
      end

      def move_deadline(dot)
        @deadline = dot
        @interrupts.deadline_changed
      end

      def edges_at(counter_value)
        @edges + (counter_value / @values_per_edge) - (@counted_until / @values_per_edge)
      end

      # The bits go out from the highest, and those that arrive take their places from the lowest.
      def data_now
        return @data unless transferring?

        moved_bits = edges_at(@system_counter.value) / EDGES_PER_BIT

        Bits.wrap_to_byte(@data << moved_bits) | (@received >> (BITS_PER_BYTE - moved_bits))
      end
    end
  end
end
