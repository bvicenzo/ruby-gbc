# frozen_string_literal: true

require_relative '../frontends/config'
require_relative '../frontends/screenshots'
require_relative '../frontends/window'
require_relative 'boot_rom_folder'
require_relative 'command'
require_relative 'config_file'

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
        COLOUR_CORRECTION = true
        COLOUR_CORRECTION_HELP = [
          'on the Color, show the colours as its screen does;',
          'yes if nobody says'
        ].freeze

        CONFIG_HELP = [
          'the file that says which keys and buttons do what;',
          'ruby-gbc/config.yml in $XDG_CONFIG_HOME, or in ~/.config,',
          'if nobody says'
        ].freeze

        USUAL_BOOT_ROM_HELP = [
          'If nobody says, that of the folder boot-roms, if there',
          'is one (README, The logo)'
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
          options.on('--config FILE', *CONFIG_HELP) { |path| @config_path = path }
        end

        def define_common_options(options)
          super
          options.separator ''
          options.separator Frontends::Config::HELP
        end

        def check_options
          raise InvalidUsage, '`run` comes before the options' if @rom_path == 'run'
          raise InvalidUsage, "the scale cannot be #{@scale}" unless @scale.positive?
        end

        # The window opens last, so that nothing that is wrong with the files makes it flash on the screen. The format
        # of the states comes before the console (`Saves::StateFormat#initialize`).
        def play
          config = ConfigFile.new(@config_path).read
          format = Saves::StateFormat.new(cartridge:, model:)
          game = console
          chosen_jit = jit
          battery_keeper = game.battery_ram ? battery_keeper_of(game) : Saves::NoBattery
          sound = Frontends::Window::SoundStream.open
          window = open_window(sound:)
          window.follow(config)
          window.keep_states_in(state_slots_of(game, format:, battery_keeper:))
          window.correct_colours if @colour_correction && on_the_color?
          drive(game, frontend: window, jit: chosen_jit, battery_keeper:)
        ensure
          window&.close
          sound&.close
        end

        def open_window(sound:)
          screenshots = Frontends::Screenshots.new(name: File.basename(@rom_path, '.*'))

          Frontends::Window.new(screenshots:, messages: @output, scale: @scale, sound:)
        end

        def usual_boot_rom_path = BootRomFolder.new.find(model)

        # The original has a screen of its own, with greys and nothing to correct.
        def on_the_color? = model != Dmg

        def state_slots_of(game, **)
          files = Saves::StateFiles.new(directory: Saves::Directory.new, rom_path: @rom_path)

          Saves::StateSlots.new(console: game, files:, **)
        end

        def battery_keeper_of(game)
          path = Saves::Directory.new.path_for(@rom_path)

          battery_keeper_with(path, game, time: Saves::TimeOfDay)
        end
      end
    end
  end
end
