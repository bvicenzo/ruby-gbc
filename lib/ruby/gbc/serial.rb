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
      # The clock of this console moves 8192 bits a second, and there are 4 194 304 dots in a second.
      DOTS_PER_BIT = 4_194_304 / 8_192
      DOTS_PER_TRANSFER = BITS_PER_BYTE * DOTS_PER_BIT

      # A time that no run reaches, and that is still a small Integer for Ruby: more than 30 000 years of dots.
      NEVER = (2**62) - 1

      # The end of a cable with no console, whose wire reads 1.
      class NothingConnected
        def exchange(_byte) = 0xFF
      end

      # When the port has to catch up for the CPU to be interrupted in time, in dots of the clock.
      attr_reader :deadline

      # `clock` answers `elapsed_dots`. `link` is what is at the other end of the cable: `exchange` takes the byte that
      # this console sends, and gives the one that it receives.
      def initialize(clock:, interrupts:, link: NothingConnected.new)
        @clock = clock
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

      # Ends the transfer whose time has come.
      def catch_up
        return if @clock.elapsed_dots < @deadline

        @data = @received
        @control &= ~TRANSFER_ENABLE # glossary: bits-off
        @deadline = NEVER
        @interrupts.request(InterruptController::SERIAL)
      end

      private

      # Any write ends the transfer that was running, and leaves in SB the bits that had moved, as in SameBoy, which
      # counts the bits from zero again (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, GB_IO_SC).
      def write_control(value)
        @data = data_now
        @control = value & (TRANSFER_ENABLE | CLOCK_SELECT)
        @deadline = NEVER
        start_transfer if @control.allbits?(TRANSFER_ENABLE | CLOCK_SELECT)
      end

      def start_transfer
        @received = @link.exchange(@data)
        @deadline = @clock.elapsed_dots + DOTS_PER_TRANSFER
      end

      # The bits go out from the highest, and those that arrive take their places from the lowest.
      def data_now
        return @data if @deadline == NEVER

        dots_left = @deadline - @clock.elapsed_dots
        moved_bits = BITS_PER_BYTE - dots_left.ceildiv(DOTS_PER_BIT)

        Bits.wrap_to_byte(@data << moved_bits) | (@received >> (BITS_PER_BYTE - moved_bits))
      end
    end
  end
end
