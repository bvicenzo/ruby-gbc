# frozen_string_literal: true

require 'optparse'
require_relative '../frontends/jit'
require_relative '../saves'
require_relative 'game'

module Ruby
  module Gbc
    class CommandLine
      # What the ways of playing a ROM have in common: one ROM, the console that runs it, and the JIT. Each of them has
      # a BANNER, the first lines of its help, and adds its options in `define_options(options)`. When nobody chooses a
      # boot ROM, its BOOT_ROM_FOLDER may have one, and USUAL_BOOT_ROM_HELP explains it.
      class Command
        MODEL_HELP = [
          "#{Models::DMG}, the original Game Boy, or #{Models::CGB}, the Color;",
          'the one that the game was made for if nobody says'
        ].freeze
        PALETTE_NAMES = Cgb::CompatibilityPalettes.names
        PALETTE_HELP = [
          'the colours of a game of the original on the Color: which',
          'buttons to hold when the console is turned on.',
          *PALETTE_NAMES.each_slice(6).map { |names| "  #{names.join(', ')}" },
          'If nobody says, those of the console for that game'
        ].freeze
        JIT_HELP = [
          "the compiler that makes Ruby faster: #{Frontends::Jit::NAMES.join(', ')};",
          "#{Frontends::Jit::PREFERRED.first} if nobody says"
        ].freeze

        BOOT_ROM_HELP = [
          'the program that shows the logo before the game, of the',
          'console that plays it; --no-boot-rom starts in the game.'
        ].freeze

        # Raises InvalidUsage.
        def initialize(arguments, output:, errors:)
          @output = output
          @errors = errors
          @rom_path, *others = parser.parse(arguments)
          return if @answer

          check_options
          raise InvalidUsage, "only one ROM at a time, and not #{others.first.inspect} too" if others.any?
        rescue OptionParser::ParseError => error
          raise InvalidUsage, error.message
        end

        # Raises a Gbc::Error, or Ruby's own SystemCallError when a file cannot be read or written.
        def call
          @answer ? @output.puts(@answer) : play
        end

        private

        def parser
          OptionParser.new do |options|
            options.banner = self.class::BANNER
            options.separator ''
            define_options(options)
            define_common_options(options)
          end
        end

        def define_common_options(options)
          options.on('--model MODEL', Models::NAMES, *MODEL_HELP) { |name| @model_name = name }
          options.on('--palette BUTTONS', PALETTE_NAMES, *PALETTE_HELP) { |name| @palette_name = name }
          boot_rom_help = BOOT_ROM_HELP + self.class::USUAL_BOOT_ROM_HELP
          options.on('--[no-]boot-rom FILE', *boot_rom_help) { |path| @boot_rom_path = path }
          options.on('--jit JIT', Frontends::Jit::NAMES, *JIT_HELP) { |name| @jit_name = name }
          options.on('-h', '--help', 'show this help') { @answer = options.help }
          options.on('-v', '--version', 'show the version') { @answer = VERSION_TEXT }
        end

        # The ROM as a Game, with the options that everybody has.
        def game_of(rom_path, boot_rom_path: @boot_rom_path, model_name: @model_name, palette_name: @palette_name)
          Game.new(
            rom_path,
            model_name:,
            palette_name:,
            boot_rom_path:,
            boot_rom_folder: self.class::BOOT_ROM_FOLDER
          )
        end

        def jit
          @jit_name ? Frontends::Jit.new(@jit_name) : Frontends::Jit.default
        end
      end
    end
  end
end
