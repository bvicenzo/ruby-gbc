# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # The channel that makes noise (https://gbdev.io/pandocs/Audio_details.html#noise-channel-ch4). It is high or low
      # as the lowest bit of a shift register, the LFSR, says. The register makes numbers that look random, but it
      # always gives the same ones after a trigger.
      class Noise < ChannelWithEnvelope
        PERIOD = 3

        # The register of the period
        # (https://gbdev.io/pandocs/Audio_Registers.html#ff22--aud4poly-channel-4-frequency--randomness).
        DIVIDER_MASK = 0b0111
        SHORT_REGISTER = Bits::BIT_3
        PERIOD_SHIFT = 4
        # How long a step lasts, by the divider, before the shift doubles it so many times.
        DOTS_BY_DIVIDER = [8, 16, 32, 48, 64, 80, 96, 112].freeze
        # From this shift on, there are no steps.
        FIRST_SHIFT_WITHOUT_STEPS = 14

        # Where the new bit goes, after everything moves one place to the right: to the top of a register of 15 bits,
        # and also to the top of the 7 lowest ones when the register is short.
        LONG_REGISTER_TOP = 1 << 14
        SHORT_REGISTER_TOPS = LONG_REGISTER_TOP | (1 << 6)

        # A write to one of its registers, at a dot. The channel has already run until then.
        def write(register, value, dot)
          case register
          when LENGTH then @length.load(value)
          when ENVELOPE then write_envelope(value, dot)
          when PERIOD then write_period(value, dot)
          when CONTROL then write_control(value, dot)
          end
        end

        # Plays until a dot.
        def run(dot)
          return unless @on

          while @next_step_dot <= dot
            take_step(@next_step_dot)
            @next_step_dot += @dots_per_step
          end
        end

        private

        def reset
          super
          @shift_register = 0
          @dots_per_step = DOTS_BY_DIVIDER.first
          @new_bit_places = LONG_REGISTER_TOP
        end

        # It asks for `==`, because `!=` between `true` and `false` is a call for YJIT, and a note may have thousands of
        # steps in a frame.
        def take_step(dot)
          was_high = @high
          shift_register
          return if @high == was_high

          play(dot) if @on
        end

        def shift_register
          register = @shift_register
          moved = register >> 1 # glossary: move-bits
          equal = ((register ^ moved) & Bits::BIT_0) == 0 # glossary: flag-clear
          new_bits = equal ? @new_bit_places : 0
          @shift_register = (moved & ~@new_bit_places) | new_bits # glossary: replace-bits
          @high = (@shift_register & Bits::BIT_0) != 0 # glossary: flag-set
        end

        def write_period(value, dot)
          shift = value >> PERIOD_SHIFT # glossary: bit-field
          steps = shift < FIRST_SHIFT_WITHOUT_STEPS
          short = (value & SHORT_REGISTER) != 0 # glossary: flag-set
          @new_bit_places = short ? SHORT_REGISTER_TOPS : LONG_REGISTER_TOP
          @dots_per_step = steps ? DOTS_BY_DIVIDER[value & DIVIDER_MASK] << shift : NEVER
          @next_step_dot = steps ? [@next_step_dot, dot + @dots_per_step].min : NEVER
        end

        def start_note(dot)
          @shift_register = 0
          @high = false
          @next_step_dot = dot + @dots_per_step
        end
      end
    end
  end
end
