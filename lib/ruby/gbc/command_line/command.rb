# frozen_string_literal: true

require 'optparse'
require_relative '../frontends/driver'
require_relative '../frontends/jit'
require_relative '../saves'

module Ruby
  module Gbc
    class CommandLine
      # What the ways of playing a ROM have in common: one ROM, the console that runs it, and the JIT. Each of them has
      # a BANNER, the first lines of its help, and adds its options in `define_options(options)`.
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
          "#{Frontends::Jit::PREFERRED} if nobody says"
        ].freeze

        # The game has its own colours, or the console has none.
        class NoPaletteToChoose < Gbc::Error; end

        # Raises InvalidUsage.
        def initialize(arguments, output:, errors:)
          @output = output
          @errors = errors
          @rom_path, *others = parser.parse(arguments)
          return if @answer

          raise InvalidUsage, 'which ROM?' unless @rom_path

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
          options.on('--jit JIT', Frontends::Jit::NAMES, *JIT_HELP) { |name| @jit_name = name }
          options.on('-h', '--help', 'show this help') { @answer = options.help }
          options.on('-v', '--version', 'show the version') { @answer = VERSION_TEXT }
        end

        def console
          cartridge = Cartridge::Loader.from_file(@rom_path)
          model = Models.choose(cartridge.header, @model_name)

          Console.new(cartridge:, model:, colours: palettes_for(model))
        end

        def palettes_for(model)
          return unless @palette_name
          return Cgb::CompatibilityPalettes.named(@palette_name) if model == Cgb::NonCgbMode

          raise NoPaletteToChoose, 'only a game of the original has palettes to choose, and only with --model cgb'
        end

        # Plays until the frontend closes. The RAM of the cartridge goes to its file however the game ends.
        def drive(console, frontend:, jit:, battery_keeper:)
          follower = battery_keeper || Frontends::Driver::NobodyFollows.new

          Frontends::Driver.new(console:, frontend:, jit:, follower:).run
        ensure
          battery_keeper&.finish
        end

        # What keeps the RAM and the clock of the cartridge in a file, once they have what the file had. `time` is what
        # the clock goes by while the game is closed. Raises Saves::InvalidSave.
        def battery_keeper_with(path, console, time:)
          file = Saves::BatteryFile.new(path)
          clock = console.real_time_clock
          clock_record = clock ? Saves::ClockRecord.new(clock:, time:) : Saves::NoClockRecord

          Saves::BatteryKeeper.new(console:, file:, messages: @errors, clock_record:).tap(&:load)
        end

        def jit
          @jit_name ? Frontends::Jit.new(@jit_name) : Frontends::Jit.default
        end
      end
    end
  end
end
