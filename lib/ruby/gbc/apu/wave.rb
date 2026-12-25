# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # The channel that plays a wave drawn by the program
      # (https://gbdev.io/pandocs/Audio_details.html#wave-channel-ch3): 32 samples from 0 to 15, two in each byte of a
      # small RAM of its own, the high half first.
      class Wave < Channel
        include Pitch

        CONVERTER = 0
        LEVEL = 2

        CONVERTER_POWER = Bits::BIT_7
        # The bits 5 and 6 of the level say how much of a sample is played, here in quarters: nothing, all, a half or a
        # quarter (https://gbdev.io/pandocs/Audio_Registers.html#ff1c--aud3level-channel-3-output-level).
        LEVEL_SHIFT = 5
        LEVEL_MASK = 0b0011
        QUARTERS_BY_LEVEL = [0, 4, 2, 1].freeze

        # https://gbdev.io/pandocs/Audio_Registers.html#ff1b--aud3len-channel-3-length-timer-write-only
        LONGEST_NOTE = 256
        BYTES = 16
        POSITION_MASK = (BYTES * 2) - 1

        # The period counts up once in 2 dots
        # (https://gbdev.io/pandocs/Audio_Registers.html#ff1d--aud3low-channel-3-period-low-write-only).
        DOTS_PER_UNIT = 2
        # What the first step of a note lasts beyond the others
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, sample_countdown of GB_IO_NR34).
        DELAY_IN_DOTS = 6

        # A new note during another damages the wave when the other is about to read it: only the first byte if the read
        # is from the first 4, or else as many (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        BYTES_DAMAGED = 4

        # What the CPU reads while the RAM is busy.
        LOCKED = 0xFF

        def initialize(number, mixer:, sequencer:)
          # On the hardware it has random numbers at first, different in each console
          # (https://github.com/LIJI32/SameBoy/blob/master/Core/gb.c, GB_IO_WAV_START).
          @ram = Array.new(BYTES, 0)
          super(number, mixer:, sequencer:, longest_note: LONGEST_NOTE)
        end

        # A write to one of its registers, at a dot. The channel has already run until then.
        def write(register, value, dot)
          case register
          when CONVERTER then write_converter(value, dot)
          when LENGTH then @length.load(value)
          when LEVEL then write_level(value, dot)
          when PERIOD_LOW then write_period_low(value, dot)
          else write_control(value, dot)
          end
        end

        # During a note, the DMG gives the RAM to the CPU only at the dots when the channel reads it, and the address is
        # that of the channel (https://gbdev.io/pandocs/Audio_Registers.html#ff30ff3f--wave-pattern-ram).
        def read_ram(position, dot)
          return @ram[position] unless @on

          reading?(dot) ? @byte : LOCKED
        end

        def write_ram(position, value, dot)
          return @ram[position] = value unless @on

          @ram[byte_position(@position)] = value if reading?(dot)
        end

        # Plays until a dot.
        def run(dot)
          return if !@on || dot < @next_step_dot
          return skip_steps(dot) if @quarters.zero?

          while @next_step_dot <= dot
            take_steps(1)
            play(@last_read_dot)
          end
        end

        private

        def reset
          super
          @converter_on = false
          @quarters = 0
          change_period(0, 0)
          @position = 0
          # What the channel read last. It plays this, and not the RAM.
          @byte = 0
          @last_read_dot = 0
        end

        def write_converter(value, dot)
          @converter_on = (value & CONVERTER_POWER) != 0 # glossary: flag-set

          @converter_on ? play(dot) : disconnect(dot)
        end

        def write_level(value, dot)
          @quarters = QUARTERS_BY_LEVEL[(value >> LEVEL_SHIFT) & LEVEL_MASK] # glossary: bit-field
          play(dot) if @converter_on
        end

        # The wave starts again, but the byte is still the last one that was read. When the channel is reading at that
        # moment, it reads the first (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR34).
        def trigger(dot)
          if @on && @next_step_dot - dot == DOTS_PER_UNIT
            damage_wave
            @byte = @ram[0]
          end
          @position = 0
          return unless @converter_on

          @next_step_dot = dot + @dots_per_step + DELAY_IN_DOTS
          @on = true
          play(dot)
        end

        def damage_wave
          position = byte_position(@position + 1)
          return @ram[0] = @ram[position] if position < BYTES_DAMAGED

          @ram[0, BYTES_DAMAGED] = @ram[position - (position % BYTES_DAMAGED), BYTES_DAMAGED]
        end

        def play(dot)
          @mixer.play(@number, @on ? (sample * @quarters) >> 2 : 0, dot) # glossary: move-bits
        end

        def sample
          return @byte >> 4 if (@position & Bits::BIT_0) == 0 # glossary: flag-clear, high-nibble

          @byte & Bits::LOW_NIBBLE_MASK # glossary: low-nibble
        end

        # Goes to where the wave would be, with nothing to hear on the way.
        def skip_steps(dot)
          take_steps(((dot - @next_step_dot) / @dots_per_step) + 1)
        end

        def take_steps(count)
          @position = (@position + count) & POSITION_MASK # glossary: low-bits
          @byte = @ram[byte_position(@position)]
          @last_read_dot = @next_step_dot + ((count - 1) * @dots_per_step)
          @next_step_dot = @last_read_dot + @dots_per_step
        end

        def reading?(dot) = @last_read_dot == dot

        def byte_position(position)
          (position & POSITION_MASK) >> 1 # glossary: low-bits
        end
      end
    end
  end
end
