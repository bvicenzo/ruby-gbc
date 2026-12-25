# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # Slides the pitch of the first channel. Two details are not as on the DMG
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, channel_1_restart_hold and GB_IO_NR10).
        class Sweep < Apu::Sweep
          DOTS_WITHOUT_PERIOD = 6

          private

          def one_more_at_write?(was_downwards) = was_downwards
        end
      end
    end
  end
end
