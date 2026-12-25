# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # The volume of a channel, and how it goes up or down by itself
      # (https://gbdev.io/pandocs/Audio_Registers.html#ff12--aud1env-channel-1-volume--envelope).
      #
      # Three moments of the sequencer move it (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c,
      # GB_apu_div_event and GB_apu_div_secondary_event):
      #
      # - `count`, once in 8 steps: one tick less until the volume moves;
      # - `prepare`, in the middle of each step: if no tick is left, the volume will move at the next one;
      # - `move`, at each step: the volume moves, if it was prepared.
      #
      # So a program that writes a pace where there was none does not wait for the whole of it.
      class Envelope
        # The bits of the register: the initial volume, the direction, and how many ticks there are in a move.
        INITIAL_VOLUME_SHIFT = 4
        UPWARDS = Bits::BIT_3
        PACE_MASK = 0b0000_0111
        # With all of these off, the converter of the channel has no power
        # (https://gbdev.io/pandocs/Audio_details.html#dacs).
        CONVERTER_BITS = 0b1111_1000

        LOUDEST = 15
        VOLUMES = 16
        # After 0 the ticks left go to 7 again. So with a pace of 0 there are 8 from one end to the next, and nothing
        # moves there.
        TICKS_WITHOUT_PACE = 8
        TICKS_MASK = TICKS_WITHOUT_PACE - 1

        # What is in the wires of the DMG for a moment, before the value that a program writes.
        BEFORE_ANY_VALUE = 0xFF

        # From 0 to 15.
        attr_reader :volume

        def initialize
          @volume = 0
          @ticks_left = 0
          # Whether it moves at the next step, and whether that is past the last volume.
          @prepared = false
          @past_the_end = false
          # Whether it did not get to its last volume yet.
          @moving = false
          write(0)
        end

        def write(value)
          @initial_volume = value >> INITIAL_VOLUME_SHIFT # glossary: high-nibble
          @upwards = (value & UPWARDS) != 0 # glossary: flag-set
          @pace = value & PACE_MASK # glossary: low-bits
          @converter_on = (value & CONVERTER_BITS) != 0 # glossary: flag-set
        end

        # A write while the channel sounds changes the volume at once, and does not start the envelope again. Programs
        # use it to set the volume by hand (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior, "Zombie"
        # mode). The DMG differs from unit to unit, but for a write of $x8 over $x8, which always adds 1.
        def rewrite(value)
          replace(BEFORE_ANY_VALUE)
          replace(value)
        end

        def converter_on? = @converter_on

        # A new note. When the next step of the sequencer counts, that one does not count for it.
        def trigger(before_tick:)
          @volume = @initial_volume
          @moving = true
          @prepared = false
          @ticks_left = @pace
          @ticks_left += 1 if before_tick
        end

        # One of the 64 ticks in each second.
        def count
          @ticks_left = (@ticks_left - 1) & TICKS_MASK unless @prepared # glossary: low-bits
        end

        def prepare
          return if @prepared || !@ticks_left.zero?

          @ticks_left = @pace
          @prepared = @pace.positive?
          @past_the_end = @volume == (@upwards ? LOUDEST : 0)
        end

        # Calls the block if the volume moves.
        def move
          return unless @prepared

          give_up_move
          return unless @moving && @pace.positive?

          step
          yield if block_given?
        end

        private

        # The value of the register changes under a note (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c,
        # _nrx2_glitch).
        def replace(value)
          unpaced = @moving && @pace.zero?
          upwards_before = @upwards
          write(value)
          turned = @upwards != upwards_before

          follow_new_pace if @prepared
          turn(unpaced) if turned
          step if unpaced && moves_at_once?(turned)
        end

        def follow_new_pace
          @ticks_left = @pace
          give_up_move if @pace.zero?
        end

        # The new direction counts the volume from the other end, but not from the same number in each case.
        def turn(unpaced)
          return @volume = LOUDEST - @volume if @upwards && unpaced

          @volume = ((@upwards ? LOUDEST - 1 : VOLUMES) - @volume) % VOLUMES
        end

        # A pace where there was none moves the volume, and so does a second write of $x8.
        def moves_at_once?(turned)
          turned ? !@upwards && @pace.positive? : @upwards || @pace.positive?
        end

        def give_up_move
          @prepared = false
          @moving = false if @past_the_end
        end

        def step
          @volume = (@volume + (@upwards ? 1 : -1)) % VOLUMES
        end
      end
    end
  end
end
