# frozen_string_literal: true

module Ruby
  module Gbc
    # The eight buttons, which reach the console through four wires (https://gbdev.io/pandocs/Joypad_Input.html). They
    # are in two groups of four, and a program says which groups are connected to the wires. A wire is low, and its bit
    # reads 0, while a button connected to it is held.
    #
    # Whoever plays hands over all the buttons that are held, as one number. Nothing here asks for them.
    class Joypad
      # The register JOYP, once called P1.
      SELECTION_AND_WIRES = 0xFF00
      ADDRESSES = [SELECTION_AND_WIRES].freeze

      # The buttons that are held, one bit for each. The 4 lowest are the directions, and the 4 highest the others, in
      # the order of the wires.
      RIGHT = Bits::BIT_0
      LEFT = Bits::BIT_1
      UP = Bits::BIT_2
      DOWN = Bits::BIT_3
      A = Bits::BIT_4
      B = Bits::BIT_5
      SELECT = Bits::BIT_6
      START = Bits::BIT_7

      # In the register, 0 selects the group.
      DIRECTIONS_NOT_SELECTED = Bits::BIT_4
      BUTTONS_NOT_SELECTED = Bits::BIT_5
      SELECTION_MASK = DIRECTIONS_NOT_SELECTED | BUTTONS_NOT_SELECTED
      # The others read 1 (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      UNUSED_BITS = 0b1100_0000

      # One bit for each of the four wires. With no button held, all of them are high.
      WIRES_MASK = Bits::LOW_NIBBLE_MASK

      # `selection` is what the boot ROM leaves in the bits that select the groups: both selected, if nobody says.
      def initialize(interrupts:, selection: 0)
        @interrupts = interrupts
        @selection = selection
        @held = 0
        @wires = WIRES_MASK
      end

      def read(_address)
        UNUSED_BITS | @selection | @wires # glossary: bits-on
      end

      def write(_address, value)
        @selection = value & SELECTION_MASK # glossary: keep-bits
        update_wires
      end

      # From now on, and until the next time, these are the ones that are held.
      def buttons=(held)
        @held = held
        update_wires
      end

      # Whether a button of a selected group is held. It is what takes the console out of `STOP`.
      def wire_low? = @wires != WIRES_MASK

      private

      # The interrupt is requested when a wire goes low and all of them were high: with a button held already, another
      # requests nothing (plans/15-joypad.md, decision 4).
      def update_wires
        low_before = wire_low?
        directions = @selection.nobits?(DIRECTIONS_NOT_SELECTED) ? @held & WIRES_MASK : 0 # glossary: low-nibble
        buttons = @selection.nobits?(BUTTONS_NOT_SELECTED) ? @held >> Bits::NIBBLE_WIDTH : 0 # glossary: high-nibble
        @wires = WIRES_MASK & ~(directions | buttons) # glossary: bits-off

        @interrupts.request(InterruptController::JOYPAD) if wire_low? && !low_before
      end
    end
  end
end
