# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # On Linux most desktops play the sound with PipeWire or PulseAudio, and raylib talks to both through the same
      # library, libpulse. If nobody says how early it should ask for the samples, it asks for more at a time than the
      # stream of Window::SoundStream has, and what is missing is silence: the game is slow and the sound has holes
      # (docs/inherited-findings.md). The library reads the wish from the environment
      # (https://docs.pipewire.org/page_man_pipewire-pulse_1.html).
      module SoundLatency
        VARIABLE = 'PULSE_LATENCY_MSEC'
        # In thousandths of a second. It has to be less than a chunk of SoundPacing, which is 16.75 of them.
        LATENCY = '15'

        # Before the sound device is open. `environment` is ENV, and `system` the name that Ruby gives to the system.
        # Whoever chose a value keeps it.
        def self.request(environment:, system:)
          environment[VARIABLE] ||= LATENCY if system.include?('linux')
        end
      end
    end
  end
end
