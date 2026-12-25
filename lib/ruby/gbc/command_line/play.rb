# frozen_string_literal: true

require_relative '../frontends/keyboard'
require_relative '../frontends/screenshots'
require_relative '../frontends/window'
require_relative 'command'

module Ruby
  module Gbc
    class CommandLine
      # `ruby-gbc ROM`: plays a ROM in a window, until it is closed.
      class Play < Command
        BANNER = "#{USAGE}\nPlays a ROM in a window.\n".freeze
        SCALE_HELP = [
          'how many times larger the picture is;',
          "#{Frontends::Window::Scale::DEFAULT} if nobody says, or what fits the monitor"
        ].freeze

        def initialize(...)
          @scale = Frontends::Window::Scale::DEFAULT
          super
        end

        private

        def define_options(options)
          options.on('--scale NUMBER', OptionParser::DecimalInteger, *SCALE_HELP) { |scale| @scale = scale }
        end

        def define_common_options(options)
          super
          options.separator ''
          options.separator Frontends::Keyboard::HELP
        end

        def check_options
          raise InvalidUsage, '`run` comes before the options' if @rom_path == 'run'
          raise InvalidUsage, "the scale cannot be #{@scale}" unless @scale.positive?
        end

        # The window opens last, so that nothing that is wrong with the ROM makes it flash on the screen.
        def play
          game = console
          chosen_jit = jit
          battery_keeper = battery_keeper_with(Saves::Directory.new.path_for(@rom_path), game) if game.battery_ram
          screenshots = Frontends::Screenshots.new(name: File.basename(@rom_path, '.*'))
          sound = Frontends::Window::SoundStream.open
          window = Frontends::Window.new(screenshots:, messages: @output, scale: @scale, sound:)
          drive(game, frontend: window, jit: chosen_jit, battery_keeper:)
        ensure
          window&.close
          sound&.close
        end
      end
    end
  end
end
