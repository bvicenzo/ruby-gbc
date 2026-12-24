# frozen_string_literal: true

require 'fileutils'
require 'optparse'
require_relative '../frontends/driver'
require_relative '../frontends/headless'
require_relative '../frontends/jit'
require_relative '../frontends/png'

module Ruby
  module Gbc
    class CommandLine
      # `ruby-gbc run`: plays a ROM with no window, and prints the digest of its pictures.
      class Run
        # A second of the game.
        DEFAULT_FRAMES = 60

        DMG = 'dmg'
        CGB = 'cgb'
        MODELS = [DMG, CGB].freeze

        FRAMES_HELP = ["how many frames to play; #{DEFAULT_FRAMES}, a second, if nobody says"].freeze
        # OptionParser takes a line that starts with a dash for one more option, so the example starts with spaces.
        INPUT_HELP = [
          'the buttons to hold, as a YAML list: from which',
          'frame on, the first being 0, until the next entry',
          '  - { frame: 120, held: [start, a] }',
          '  - { frame: 125, held: [] }'
        ].freeze
        MODEL_HELP = ["#{DMG}, the original Game Boy, if nobody says; #{CGB} is still to come"].freeze
        JIT_HELP = [
          "the compiler that makes Ruby faster: #{Frontends::Jit::NAMES.join(', ')};",
          "#{Frontends::Jit::PREFERRED} if nobody says"
        ].freeze

        # Raises InvalidUsage.
        def initialize(arguments, output:)
          @output = output
          @frames = DEFAULT_FRAMES
          @model = DMG
          @rom_path, *others = parser.parse(arguments)
          return if @answer

          raise InvalidUsage, 'which ROM?' unless @rom_path
          raise InvalidUsage, "only one ROM at a time, and not #{others.first.inspect} too" if others.any?
          raise InvalidUsage, "it cannot play #{@frames} frames" unless @frames.positive?
        rescue OptionParser::ParseError => error
          raise InvalidUsage, error.message
        end

        # Raises a Gbc::Error, or Ruby's own SystemCallError when a file cannot be read or written.
        def call
          return @output.puts(@answer) if @answer
          raise ModelNotAvailable, "the Game Boy Color is not emulated yet, only the #{DMG}" if @model == CGB

          frontend = Frontends::Headless.new(frames: @frames, script:)
          parts = { console:, frontend:, jit: }
          make_room_for_picture if @picture_path
          Frontends::Driver.new(**parts).run
          @output.puts "frames: #{@frames}, digest: #{frontend.digest}"
          save_picture(frontend.last_frame) if @picture_path
        end

        private

        def parser
          @parser ||= OptionParser.new do |options|
            options.banner = 'Usage: ruby-gbc run ROM [options]'
            options.separator ''
            options.separator 'Plays a ROM with no window, and prints a digest: the fingerprint of all its pictures.'
            options.separator ''
            define_run_options(options)
            define_result_options(options)
          end
        end

        def define_run_options(options)
          options.on('--frames NUMBER', OptionParser::DecimalInteger, *FRAMES_HELP) { |frames| @frames = frames }
          options.on('--input FILE', *INPUT_HELP) { |path| @script_path = path }
          options.on('--model MODEL', MODELS, *MODEL_HELP) { |model| @model = model }
          options.on('--jit JIT', Frontends::Jit::NAMES, *JIT_HELP) { |name| @jit_name = name }
        end

        def define_result_options(options)
          options.on('--screenshot FILE', 'save the last picture as a PNG file') { |path| @picture_path = path }
          options.on('-h', '--help', 'show this help') { @answer = options.help }
          options.on('-v', '--version', 'show the version') { @answer = VERSION_TEXT }
        end

        def console = Console.new(cartridge: Cartridge::Loader.from_file(@rom_path))

        def script
          @script_path ? Joypad::Script.load(@script_path) : Joypad::Script.new([])
        end

        def jit
          @jit_name ? Frontends::Jit.new(@jit_name) : Frontends::Jit.default
        end

        # Before the game is played, so that a path that cannot be written does not waste the run.
        def make_room_for_picture
          FileUtils.mkdir_p(File.dirname(@picture_path))
          File.open(@picture_path, 'ab') { nil }
        end

        def save_picture(frame_buffer)
          File.binwrite(@picture_path, Frontends::Png.encode(frame_buffer))
        end
      end
    end
  end
end
