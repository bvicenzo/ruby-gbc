# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # On Linux most desktops play the sound with PipeWire or PulseAudio, and raylib talks to both through the same
      # library, libpulse. If nobody says how early it should ask for the samples, it asks for more at a time than the
      # stream of Window::SoundStream has, and what is missing is silence: the game is slow and the sound has holes
      # (docs/benchmarks.md, "The pace of the sound card"). The library reads the wish from the environment
      # (https://docs.pipewire.org/page_man_pipewire-pulse_1.html).
      module SoundLatency
        VARIABLE = 'PULSE_LATENCY_MSEC'
        # In thousandths of a second. In this time the card must play fewer samples than a chunk of SoundPacing has, and
        # it counts them at a rate of its own, up to 192 000 a second.
        LATENCY = '4'

        # Before the sound device is open. `environment` is ENV, and `system` the name that Ruby gives to the system.
        # Whoever chose a value keeps it.
        def self.request(environment:, system:)
          environment[VARIABLE] ||= LATENCY if system.include?('linux')
        end
      end
    end
  end
end
