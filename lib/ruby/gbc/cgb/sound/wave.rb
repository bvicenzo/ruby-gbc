# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # The third channel of the Color. During a note, a program always gets to the RAM of the wave, at the byte that
        # the channel is playing (https://gbdev.io/pandocs/Audio_Registers.html#ff30ff3f--wave-pattern-ram), and a new
        # note does not damage it (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior).
        class Wave < Apu::Wave
          include LostLength

          def read_ram(position, _dot) = @ram[place_of(position)]

          def write_ram(position, value, _dot)
            @ram[place_of(position)] = value
          end

          private

          def place_of(position) = @on ? byte_position(@position) : position

          def damage_wave; end
        end
      end
    end
  end
end
