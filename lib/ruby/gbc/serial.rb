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
      # The other bits of SC read 1 on the DMG (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      UNUSED_CONTROL_BITS = 0b0111_1110

      BITS_PER_BYTE = 8
      # The clock of the port changes when the bit 7 of the system counter goes from 1 to 0, a falling edge. It takes
      # two to move a bit, 512 dots, which makes the 8192 bits a second of the documentation.
      DOTS_PER_EDGE = 256
      EDGES_PER_BIT = 2
      EDGES_PER_TRANSFER = BITS_PER_BYTE * EDGES_PER_BIT

      # The end of a cable with no console, whose wire reads 1.
      class NothingConnected
        def exchange(_byte) = 0xFF
      end

      # When the port has to catch up for the CPU to be interrupted in time, in dots of the clock.
      attr_reader :deadline

      # `clock` answers `elapsed_dots`. `link` is what is at the other end of the cable: `exchange` takes the byte that
      # this console sends, and gives the one that it receives.
      def initialize(clock:, system_counter:, interrupts:, link: NothingConnected.new)
        @clock = clock
        @system_counter = system_counter
        @interrupts = interrupts
        @link = link
        @data = 0
        @received = 0
        @control = 0
        @deadline = NEVER
      end

      def read(address)
        catch_up

        address == DATA ? data_now : @control | UNUSED_CONTROL_BITS # glossary: bits-on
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
        edges += 1 if (last_value & (DOTS_PER_EDGE / 2)) != 0 # glossary: flag-set
        count_from(edges, since: 0)
      end

      private

      # Any write ends the transfer that was running, and leaves in SB the bits that had moved. SameBoy also counts from
      # zero again, but a write in the second half of a bit moves that bit first
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, GB_IO_SC). No test ROM that we found judges it.
      def write_control(value)
        @data = data_now
        @control = value & (TRANSFER_ENABLE | CLOCK_SELECT)
        move_deadline(NEVER)
        start_transfer if transferring?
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
        last_edge = (since / DOTS_PER_EDGE) + EDGES_PER_TRANSFER - edges
        move_deadline(@system_counter.dot_of(last_edge * DOTS_PER_EDGE))
      end

      def move_deadline(dot)
        @deadline = dot
        @interrupts.deadline_changed
      end

      def edges_at(counter_value)
        @edges + (counter_value / DOTS_PER_EDGE) - (@counted_until / DOTS_PER_EDGE)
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
