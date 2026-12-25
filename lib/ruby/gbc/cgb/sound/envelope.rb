# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # The volume of a channel. From revision D on, the value that a program writes comes with nothing before it
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, nrx2_glitch).
        class Envelope < Apu::Envelope
          def rewrite(value) = replace(value)
        end
      end
    end
  end
end
