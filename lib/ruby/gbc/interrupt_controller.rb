# frozen_string_literal: true

module Ruby
  module Gbc
    # Remembers which interrupts the devices requested and which ones the program enabled, in the registers IF and IE
    # (https://gbdev.io/pandocs/Interrupts.html). The CPU asks for `pending` before each instruction, so it is kept up
    # to date instead of being computed there.
    class InterruptController
      INTERRUPT_FLAG = 0xFF0F
      INTERRUPT_ENABLE = Bus::INTERRUPT_ENABLE
      ADDRESSES = [INTERRUPT_FLAG, INTERRUPT_ENABLE].freeze

      # The bit of each source in both registers. The lower the bit, the higher the priority.
      VBLANK = Bits::BIT_0
      STAT = Bits::BIT_1
      TIMER = Bits::BIT_2
      SERIAL = Bits::BIT_3
      JOYPAD = Bits::BIT_4

      # What `highest_priority` gives when there is none.
      NO_SOURCE = 0

      # Where the routine of each source is (https://gbdev.io/pandocs/Interrupt_Sources.html). With no source, the CPU
      # was about to run a handler, and there is none to run any more: it goes to $0000
      # (https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/interrupts/ie_push.s, round 1).
      HANDLER_ADDRESSES = {
        NO_SOURCE => 0x0000,
        VBLANK => 0x0040,
        STAT => 0x0048,
        TIMER => 0x0050,
        SERIAL => 0x0058,
        JOYPAD => 0x0060
      }.freeze

      SOURCES_MASK = VBLANK | STAT | TIMER | SERIAL | JOYPAD
      # The bits of IF with no source read 1
      # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 4.7).
      UNUSED_FLAG_BITS = 0b1110_0000

      # The interrupts that are both requested and enabled, one bit for each source.
      attr_reader :pending

      # The nearest of the deadlines of the devices, in dots of the clock. Nobody has to catch up before it comes, so
      # the console only compares it with the clock after each instruction.
      attr_reader :next_deadline

      # `requested` has the bits of the interrupts that are requested from the start.
      def initialize(requested: 0)
        @requested = requested
        @enabled = 0
        @pending = 0
        @devices = []
        @next_deadline = NEVER
      end

      # Tells which device requests interrupts by the clock. It catches up before a program sees IF, or its request
      # could still be missing. The device answers `deadline`, and calls `deadline_changed` when it moves.
      def attach(device)
        @devices << device
        deadline_changed
      end

      # The device is not in the console any more, and nobody waits for what it would request.
      def detach(device)
        @devices.delete(device)
        deadline_changed
      end

      def deadline_changed
        @next_deadline = NEVER
        @devices.each { |device| @next_deadline = device.deadline if device.deadline < @next_deadline }
      end

      # Lets every device request what it has to request by some dot.
      def catch_up_devices(dot)
        @devices.each { |device| device.catch_up(dot) }
      end

      def request(source)
        @requested |= source # glossary: bits-on
        @pending = @requested & @enabled
      end

      def read(address)
        # Its 3 high bits hold what was written, and have no source.
        return @enabled if address == INTERRUPT_ENABLE

        catch_up_devices_until_now
        @requested | UNUSED_FLAG_BITS # glossary: bits-on
      end

      def write(address, value)
        if address == INTERRUPT_ENABLE
          @enabled = value
        else
          catch_up_devices_until_now
          @requested = value & SOURCES_MASK # glossary: low-bits
        end

        @pending = @requested & @enabled
      end

      # The source of the pending interrupt that goes first, or 0 when there is none.
      def highest_priority
        catch_up_devices_until_now

        @pending & -@pending # glossary: lowest-bit
      end

      # Discards the request of a source, and gives the address of its handler. If the source requests it again until
      # that dot, the new request goes too.
      def acknowledge(source, dot)
        catch_up_devices(dot)
        @requested &= ~source # glossary: bits-off
        @pending = @requested & @enabled

        HANDLER_ADDRESSES.fetch(source)
      end

      private

      def catch_up_devices_until_now
        @devices.each(&:catch_up)
      end
    end
  end
end
