# frozen_string_literal: true

module Ruby
  module Gbc
    # Everything around the console that a person, or a program, sees and touches. The console never loads it
    # (docs/architecture.md, Layout and loading).
    module Frontends
      # Runs a console for a frontend, frame by frame. A frontend is any object that answers:
      #
      # - `closed?`: whether to stop, asked before each frame;
      # - `paused?`: whether the console stands still. If so, it is given the same picture again;
      # - `buttons`: those that are held during the next frame, as the number that `Console#buttons=` takes;
      # - `play(samples)`: takes the sound of the frame that has just ended, 48 000 samples a second, the left and the
      #   right of each in turns. There is none while it is paused;
      # - `present(frame_buffer)`: takes the picture of the frame that has just ended, which is valid until the next one
      #   ends (docs/architecture.md, Frame buffer contract).
      class Driver
        # How long the emulator runs before the JIT starts: a second of the game.
        INTERPRETED_FRAMES = 60

        # Follows a run and does nothing.
        class NobodyFollows
          def frame_ended = nil

          def finish = nil
        end

        # `jit` answers `start`, and `allow_compiling`, which it is told before each frame that runs. `follower` answers
        # `frame_ended`, which it is told after each of them, and `finish`, which it is told once, however the run ends.
        def initialize(console:, frontend:, jit:, follower: NobodyFollows.new)
          @console = console
          @frontend = frontend
          @jit = jit
          @follower = follower
        end

        # Until the frontend closes.
        def run
          frames = 0
          until @frontend.closed?
            unless @frontend.paused?
              @jit.start if frames == INTERPRETED_FRAMES
              @jit.allow_compiling
              run_frame
              frames += 1
            end
            @frontend.present(@console.frame_buffer)
          end
        ensure
          @follower.finish
        end

        private

        def run_frame
          @console.buttons = @frontend.buttons
          @console.run_frame
          @frontend.play(@console.samples)
          @follower.frame_ended
        end
      end
    end
  end
end
