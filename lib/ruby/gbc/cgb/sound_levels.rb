# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # PCM12 and PCM34: the number that each channel gives to its converter now, from 0 to 15, with two channels in each
      # register (https://gbdev.io/pandocs/Audio_details.html#audio-digital-outputs-cgb-only). A program can only read
      # them. Test ROMs hear the sound with them.
      class SoundLevels
        FIRST_ADDRESS = 0xFF76
        ADDRESSES = [FIRST_ADDRESS, 0xFF77].freeze
        CHANNELS_PER_REGISTER = 2

        def initialize(apu)
          @apu = apu
        end

        def read(address)
          low_channel = (address - FIRST_ADDRESS) * CHANNELS_PER_REGISTER

          Bits.combine_nibbles(low: @apu.level_of(low_channel), high: @apu.level_of(low_channel + 1))
        end

        def write(_address, _value); end
      end
    end
  end
end
