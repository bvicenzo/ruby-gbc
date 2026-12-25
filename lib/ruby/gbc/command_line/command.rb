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
        DMG = 'dmg'
        CGB = 'cgb'
        MODELS = [DMG, CGB].freeze

        MODEL_HELP = ["#{DMG}, the original Game Boy, if nobody says; #{CGB} is still to come"].freeze
        JIT_HELP = [
          "the compiler that makes Ruby faster: #{Frontends::Jit::NAMES.join(', ')};",
          "#{Frontends::Jit::PREFERRED} if nobody says"
        ].freeze

        # Raises InvalidUsage.
        def initialize(arguments, output:)
          @output = output
          @model = DMG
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
          return @output.puts(@answer) if @answer
          raise ModelNotAvailable, "the Game Boy Color is not emulated yet, only the #{DMG}" if @model == CGB

          play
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
          options.on('--model MODEL', MODELS, *MODEL_HELP) { |model| @model = model }
          options.on('--jit JIT', Frontends::Jit::NAMES, *JIT_HELP) { |name| @jit_name = name }
          options.on('-h', '--help', 'show this help') { @answer = options.help }
          options.on('-v', '--version', 'show the version') { @answer = VERSION_TEXT }
        end

        def console = Console.new(cartridge: Cartridge::Loader.from_file(@rom_path))

        # Plays until the frontend closes. With a file, the RAM of the cartridge comes from it, and goes to it however the
        # game ends.
        def drive(console, frontend:, battery: nil)
          return Frontends::Driver.new(console:, frontend:, jit:).run unless battery

          begin
            Frontends::Driver.new(console:, frontend:, jit:, follower: battery).run
          ensure
            battery.finish
          end
        end

        # What keeps the RAM of the cartridge in a file, with what the file already had. Raises Saves::InvalidSave.
        def battery_for(console, path)
          file = Saves::BatteryFile.new(path)

          Saves::BatteryKeeper.new(console:, file:, messages: @output).tap(&:load)
        end

        def jit
          @jit_name ? Frontends::Jit.new(@jit_name) : Frontends::Jit.default
        end
      end
    end
  end
end
