# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # The game in focus, playing by itself, with no sound and no save. It starts when the cursor has rested on it
        # for a while, because to prepare it takes a tenth of a second. The first time a game is seen it plays from the
        # beginning, until its picture moves, and that moment is kept in a file. From then on it starts there.
        class Preview
          # In frames: a third of a second.
          REST = 20

          # Why the game cannot be played, or nil.
          attr_reader :problem

          # `new_game` makes, from the path of a ROM, what answers `cartridge`, `model`, `console` and
          # `way_to_play`. `files` is a
          # PreviewFiles, and `time` answers `timestamp`.
          def initialize(new_game:, files:, time: Saves::TimeOfDay)
            @new_game = new_game
            @files = files
            @time = time
          end

          # The cursor is on this game from now on.
          def focus(rom)
            @path = rom.path
            @console = nil
            @problem = nil
            @frames_rested = 0
          end

          # To be told of each frame of the menu.
          def tick
            @frames_rested += 1
            start if @frames_rested == REST
            return unless @console

            @console.run_frame
            look_for_the_start if @moving_picture
          end

          # The picture, or nil while there is none.
          def frame_buffer = @console&.frame_buffer

          private

          # The format comes before the console (`Saves::StateFormat#initialize`).
          def start
            game = @new_game.call(@path)
            @format = Saves::StateFormat.new(cartridge: game.cartridge, model: game.model)
            @name = "#{@format.rom_digest}-#{game.way_to_play}"
            console = game.console
            @moving_picture = go_to_the_start(console) ? nil : MovingPicture.new
            @console = console
          rescue Gbc::Error, SystemCallError => error
            @problem = ErrorSentence.reason(error)
          end

          # Whether there is a state that can still be used.
          def go_to_the_start(console)
            bytes = @files.read(@name)
            return false unless bytes

            @format.restore(console, bytes)
            true
          rescue Saves::InvalidState
            false
          end

          def look_for_the_start
            @moving_picture.look_at(@console.frame_buffer)
            return unless @moving_picture.found?

            @files.write(@name, @format.encode(@console, saved_at: @time.timestamp))
            @moving_picture = nil
          end
        end
      end
    end
  end
end
