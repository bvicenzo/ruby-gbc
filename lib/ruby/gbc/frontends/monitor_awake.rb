# frozen_string_literal: true

require_relative '../error_sentence'

module Ruby
  module Gbc
    module Frontends
      # Keeps the monitor on while somebody plays. The system turns it off when nobody uses the keyboard or the mouse
      # for a while, and does not count a gamepad.
      #
      # Each desktop has its own way to ask. A way answers `start` and `go_on`, which it is told again and again, and
      # both raise Unavailable when it does not work. It also answers `stop`, which never fails.
      class MonitorAwake
        # The message says why.
        class Unavailable < Gbc::Error; end

        # For a system with no way that we know, and for the specs. The monitor may go off, and the game goes on.
        module NoWay
          def self.start = nil

          def self.go_on = nil

          def self.stop = nil
        end

        # The way that the desktop of this `environment`, such as ENV, has. `messages` gets why it did not work, if it
        # did not. The service that desktops share comes first, on Hyprland too: there, what turns the monitor off may
        # have it, as Omarchy does, and then it knows that somebody plays, instead of being told to count again.
        def self.for(environment:, messages:)
          new(ScreenSaver.find(environment) || Hyprland.find(environment) || NoWay, messages:)
        end

        def initialize(way = NoWay, messages: $stderr)
          @way = way
          @messages = messages
          @on = false
        end

        # To be told in each frame whether somebody plays. When the way fails it says so, once, and is not asked again:
        # that the monitor goes off is no reason to stop a game.
        def playing(now)
          if now
            @on ? @way.go_on : @way.start
          elsif @on
            @way.stop
          end
          @on = now
        rescue Unavailable => error
          @way = NoWay
          @messages.puts "the monitor may turn off while you play: #{error.message}"
        end
      end
    end
  end
end

require_relative 'monitor_awake/hyprland'
require_relative 'monitor_awake/screen_saver'
