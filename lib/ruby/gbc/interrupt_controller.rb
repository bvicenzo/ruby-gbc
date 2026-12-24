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

      # Where the routine of each source is (https://gbdev.io/pandocs/Interrupt_Sources.html).
      HANDLER_ADDRESSES = {
        VBLANK => 0x0040,
        STAT => 0x0048,
        TIMER => 0x0050,
        SERIAL => 0x0058,
        JOYPAD => 0x0060
      }.freeze
      # Where the CPU goes when it was about to run a handler, and there is none to run any more
      # (https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/interrupts/ie_push.s, round 1).
      NO_HANDLER = 0x0000

      SOURCES_MASK = VBLANK | STAT | TIMER | SERIAL | JOYPAD
      # The bits of IF with no source read 1
      # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 4.7).
      UNUSED_FLAG_BITS = 0b1110_0000

      # The interrupts that are both requested and enabled, one bit for each source.
      attr_reader :pending

      # The byte of IE. Its 3 high bits hold what was written, and have no source.
      attr_reader :enabled

      # `requested` has the bits of the interrupts that are requested from the start.
      def initialize(requested: 0)
        @requested = requested
        @enabled = 0
        @pending = 0
        @devices = []
      end

      # Tells which device requests interrupts by the clock. It catches up before a program sees IF, or its request
      # could still be missing.
      def attach(device)
        @devices << device
      end

      def request(source)
        @requested |= source
        @pending = @requested & @enabled
      end

      def read(address)
        return @enabled if address == INTERRUPT_ENABLE

        catch_up_devices
        @requested | UNUSED_FLAG_BITS
      end

      def write(address, value)
        if address == INTERRUPT_ENABLE
          @enabled = value
        else
          catch_up_devices
          @requested = value & SOURCES_MASK
        end

        @pending = @requested & @enabled
      end

      # Chooses the requested interrupt of highest priority among those that are on in `enabled`. Discards its request,
      # and gives the address of its handler.
      def acknowledge(enabled)
        catch_up_devices
        source = HANDLER_ADDRESSES.each_key.find { |candidate| (@requested & enabled).anybits?(candidate) }
        return NO_HANDLER unless source

        @requested &= ~source
        @pending = @requested & @enabled

        HANDLER_ADDRESSES.fetch(source)
      end

      private

      def catch_up_devices
        @devices.each(&:catch_up)
      end
    end
  end
end
