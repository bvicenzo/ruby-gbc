# frozen_string_literal: true

require 'fileutils'
require_relative '../frontends/driver'
require_relative '../frontends/headless'
require_relative '../frontends/png'
require_relative '../frontends/wav_file'
require_relative 'command'

module Ruby
  module Gbc
    class CommandLine
      # `ruby-gbc run`: plays a ROM with no window, and prints the digests of its pictures and of its sound.
      class Run < Command
        # A second of the game.
        DEFAULT_FRAMES = 60

        BANNER = <<~TEXT
          Usage: ruby-gbc run ROM [options]

          Plays a ROM with no window, and prints two digests: the fingerprints of all its pictures
          and of all its sound.
        TEXT
        FRAMES_HELP = ["how many frames to play; #{DEFAULT_FRAMES}, a second, if nobody says"].freeze
        # OptionParser takes a line that starts with a dash for one more option, so the example starts with spaces.
        INPUT_HELP = [
          'the buttons to hold, as a YAML list: from which',
          'frame on, the first being 0, until the next entry',
          '  - { frame: 120, held: [start, a] }',
          '  - { frame: 125, held: [] }'
        ].freeze

        SAVE_HELP = [
          'the file that keeps the RAM and the clock of the',
          'cartridge: read before the game, and written after',
          'it. The clock stands still between two runs, and',
          'forgets when the game was last played in a window'
        ].freeze

        # The digests should not depend on the files that a computer has.
        class NoBootRoms
          def find(_model) = nil
        end

        BOOT_ROM_FOLDER = NoBootRoms
        USUAL_BOOT_ROM_HELP = ['If nobody says, it starts in the game'].freeze

        # The cartridge has no battery.
        class NothingToSave < Gbc::Error; end

        def initialize(...)
          @frames = DEFAULT_FRAMES
          super
        end

        private

        def define_options(options)
          options.on('--frames NUMBER', OptionParser::DecimalInteger, *FRAMES_HELP) { |frames| @frames = frames }
          options.on('--input FILE', *INPUT_HELP) { |path| @script_path = path }
          options.on('--save FILE', *SAVE_HELP) { |path| @save_path = path }
          options.on('--screenshot FILE', 'save the last picture as a PNG file') { |path| @picture_path = path }
          options.on('--wav FILE', 'save the sound as a WAV file') { |path| @sound_path = path }
        end

        def check_options
          raise InvalidUsage, 'which ROM?' unless @rom_path
          raise InvalidUsage, "it cannot play #{@frames} frames" unless @frames.positive?
        end

        def play
          buttons = script
          game = game_of(@rom_path).console
          chosen_jit = jit
          battery_keeper = @save_path ? battery_keeper_of(game) : Saves::NoBattery
          make_room_for_picture if @picture_path
          recording = recording_of_sound if @sound_path
          frontend = Frontends::Headless.new(frames: @frames, script: buttons, recording:)
          Frontends::Driver.new(console: game, frontend:, jit: chosen_jit, follower: battery_keeper).run
          @output.puts "frames: #{@frames}", "pictures: #{frontend.digest}", "sound: #{frontend.sound_digest}"
          save_picture(frontend.last_frame) if @picture_path
        ensure
          recording&.close
        end

        def recording_of_sound
          FileUtils.mkdir_p(File.dirname(@sound_path))
          Frontends::WavFile.new(@sound_path)
        end

        def battery_keeper_of(game)
          raise NothingToSave, 'this cartridge has no battery, so there is nothing to save' unless game.battery_ram

          Saves::BatteryKeeper.open(game, path: @save_path, messages: @errors, time: Saves::NoTimeOfDay)
        end

        def script
          @script_path ? Joypad::Script.load(@script_path) : Joypad::Script.new([])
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
