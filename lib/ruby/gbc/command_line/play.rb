# frozen_string_literal: true

require_relative '../frontends/config'
require_relative '../frontends/window'
require_relative 'boot_rom_folder'
require_relative 'browser'
require_relative 'command'
require_relative 'config_file'
require_relative 'game_in_window'
require_relative 'preferences'

module Ruby
  module Gbc
    class CommandLine
      # `ruby-gbc ROM`: plays a ROM in a window, until it is closed. `ruby-gbc FOLDER`, or nothing more, lets who plays
      # choose among those of a folder.
      class Play < Command
        BANNER = <<~TEXT.freeze
          #{USAGE}
          Plays a ROM in a window. With a folder, or with nothing, it shows a list of games to choose
          from: those of that folder, of the one that the config file names, or of the folder roms, here.
        TEXT
        ROMS_DIRECTORY = 'roms'
        BOOT_ROM_FOLDER = BootRomFolder
        SCALE_HELP = [
          'how many times larger the picture is;',
          "#{Frontends::Window::Scale::DEFAULT} if nobody says, not even the config file,",
          'or what fits the monitor'
        ].freeze

        COLOUR_CORRECTION_HELP = [
          'on the Color, show the colours as its screen does;',
          'yes if nobody says'
        ].freeze

        FULL_SCREEN_HELP = 'fill the monitor; no if nobody says'

        CONFIG_HELP = [
          'the file that says which keys and buttons do what;',
          'ruby-gbc/config.yml in $XDG_CONFIG_HOME, or in ~/.config,',
          'if nobody says'
        ].freeze

        USUAL_BOOT_ROM_HELP = [
          'If nobody says, that of the folder boot-roms, if there',
          'is one (README, The logo)'
        ].freeze

        private

        def define_options(options)
          options.on('--scale NUMBER', OptionParser::DecimalInteger, *SCALE_HELP) { |scale| @scale = scale }
          options.on('--[no-]colour-correction', *COLOUR_CORRECTION_HELP) { |wanted| @colour_correction = wanted }
          options.on('--[no-]full-screen', FULL_SCREEN_HELP) { |wanted| @full_screen = wanted }
          options.on('--config FILE', *CONFIG_HELP) { |path| @config_path = path }
        end

        def define_common_options(options)
          super
          options.separator ''
          options.separator Frontends::Config::HELP
        end

        def check_options
          raise InvalidUsage, '`run` comes before the options' if @rom_path == 'run'
          raise InvalidUsage, "the scale cannot be #{@scale}" if @scale && !@scale.positive?
        end

        # A folder, or nothing, is the list of its games.
        def play
          @preferences = Preferences.new(ConfigFile.new(@config_path), options: chosen_options)
          folder = folder_to_browse

          folder ? browse(folder) : play_one
        end

        def chosen_options
          {
            scale: @scale,
            full_screen: @full_screen,
            colour_correction: @colour_correction,
            model: @model_name,
            palette: @palette_name
          }.compact
        end

        # Or nil, when the command line names a ROM.
        def folder_to_browse
          return (@rom_path if File.directory?(@rom_path)) if @rom_path

          roms_directory = @preferences.config.roms_directory
          return expanded(roms_directory) if roms_directory
          return ROMS_DIRECTORY if File.directory?(ROMS_DIRECTORY)

          raise InvalidUsage, "which ROM? There is no folder called #{ROMS_DIRECTORY} here to choose one from"
        end

        # `~` is the home of who plays, and `~ana` that of somebody else, who may not exist.
        def expanded(path)
          File.expand_path(path)
        rescue ArgumentError => error
          raise Frontends::Config::InvalidConfig, "roms_directory: #{error.message}"
        end

        # The window opens last, so that nothing that is wrong with the files makes it flash on the screen.
        def play_one
          game = GameInWindow.new(game_of(@rom_path), **play_options)

          in_window { |window| game.play_in(window, ways_out: %i[quit]) }
        end

        def browse(folder)
          Dir.children(folder)
          options = play_options

          in_window do |window|
            browser = Browser.new(
              folder:,
              window:,
              new_game: method(:game_of),
              new_preview: method(:preview_of),
              play_options: options
            )
            browser.run
          end
        end

        # With what who plays chose by now. A palette of the command line is an order, and one of the file a wish: that
        # is for all games, and few can have one.
        def game_of(rom_path, **others)
          palette = @preferences.chosen(:palette)
          palette_name = palette if @preferences.ordered?(:palette)

          super(rom_path, model_name: @preferences.chosen(:model), palette_name:, **others).prefer_palette(palette)
        end

        # A preview has no use for the logo.
        def preview_of(rom_path) = game_of(rom_path, boot_rom_path: false)

        def play_options = { jit:, preferences: @preferences, messages: @errors }

        def in_window
          sound = Frontends::Window::SoundStream.open
          monitor_awake = Frontends::MonitorAwake.for(environment: ENV, messages: @errors)
          window = Frontends::Window
            .new(messages: @output, scale: @preferences.chosen(:scale), sound:, monitor_awake:)
          @preferences.rule(window)
          yield window
        ensure
          keep_preferences if window
          window&.close
          sound&.close
        end

        # The volume may have changed with the keys.
        def keep_preferences
          problem = @preferences.save
          @errors.puts problem if problem
        end
      end
    end
  end
end
