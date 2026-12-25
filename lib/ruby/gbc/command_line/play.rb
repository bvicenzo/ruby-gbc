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

        # What happens when nobody says, and what the help says about it.
        COLOUR_CORRECTION = false
        COLOUR_CORRECTION_HELP = [
          'show the colours as the screen of a Game Boy Color does;',
          'as the game has them if nobody says'
        ].freeze

        def initialize(...)
          @scale = Frontends::Window::Scale::DEFAULT
          @colour_correction = COLOUR_CORRECTION
          super
        end

        private

        def define_options(options)
          options.on('--scale NUMBER', OptionParser::DecimalInteger, *SCALE_HELP) { |scale| @scale = scale }
          options.on('--[no-]colour-correction', *COLOUR_CORRECTION_HELP) { |wanted| @colour_correction = wanted }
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
          battery_keeper = battery_keeper_of(game) if game.battery_ram
          screenshots = Frontends::Screenshots.new(name: File.basename(@rom_path, '.*'))
          sound = Frontends::Window::SoundStream.open
          window = Frontends::Window.new(screenshots:, messages: @output, scale: @scale, sound:)
          window.correct_colours if @colour_correction
          drive(game, frontend: window, jit: chosen_jit, battery_keeper:)
        ensure
          window&.close
          sound&.close
        end

        def battery_keeper_of(game)
          path = Saves::Directory.new.path_for(@rom_path)

          battery_keeper_with(path, game, time: Saves::TimeOfDay)
        end
      end
    end
  end
end
