# frozen_string_literal: true

require 'socket'
require_relative '../monotonic_clock'

module Ruby
  module Gbc
    module Frontends
      class MonitorAwake
        # The way of Hyprland when no program of the session has the service that other desktops have. It counts the
        # time since somebody did something, and `force_idle(0)` makes it count from the start again, for whatever turns
        # the monitor off (https://github.com/hyprwm/Hyprland/blob/v0.56.2/src/protocols/IdleNotify.cpp, `setTimers`).
        # So this asks for it from time to time, and when the game stops there is nothing to undo.
        class Hyprland
          # The names of the variables that say which Hyprland is running, and where its socket is.
          INSTANCE = 'HYPRLAND_INSTANCE_SIGNATURE'
          RUNTIME_DIRECTORY = 'XDG_RUNTIME_DIR'

          # In seconds, as the library SDL does for its games
          # (https://github.com/libsdl-org/SDL/blob/release-2.30.0/src/video/x11/SDL_x11events.c, `X11_PumpEvents`). A
          # monitor that goes off sooner still does.
          INTERVAL = 30
          # In seconds. It answers in less than a thousandth of one, so one that takes this long has stopped.
          LONGEST_ANSWER = 1

          # The same, for a Hyprland whose own config is written in Lua, and for the others, which do not understand the
          # first (https://github.com/hyprwm/Hyprland/blob/v0.56.2/src/debug/HyprCtl.cpp, `dispatchRequest`).
          COMMAND_IN_LUA = 'dispatch hl.dsp.force_idle(0)'
          COMMAND = 'dispatch forceidle 0'
          NOT_UNDERSTOOD = 'Invalid dispatcher'
          DONE = 'ok'
          # In bytes, more than any answer.
          ANSWER_SIZE = 4096

          # Nil when this is not the desktop. The variable may be of a session that ended, and then there is no socket.
          def self.find(environment)
            instance, folder = environment.values_at(INSTANCE, RUNTIME_DIRECTORY)
            return if [instance, folder].any? { |value| value.to_s.empty? }

            path = File.join(folder, 'hypr', instance, '.socket.sock')
            new(path) if File.socket?(path)
          end

          # `clock` answers `call` with seconds.
          def initialize(socket_path, clock: MonotonicClock, longest_answer: LONGEST_ANSWER)
            @socket_path = socket_path
            @clock = clock
            @longest_answer = longest_answer
            @command = COMMAND_IN_LUA
          end

          def start
            @asked_at = @clock.call
            answer = ask(@command)
            answer = ask(@command = COMMAND) if answer == NOT_UNDERSTOOD

            raise Unavailable, "Hyprland answered #{answer.inspect}" unless answer == DONE
          end

          def go_on
            start if @clock.call - @asked_at >= INTERVAL
          end

          def stop = nil

          private

          def ask(command)
            UNIXSocket.open(@socket_path) do |socket|
              socket.write(command)
              raise Unavailable, 'Hyprland does not answer' unless socket.wait_readable(@longest_answer)

              socket.readpartial(ANSWER_SIZE)
            end
          rescue EOFError, SystemCallError => error
            raise Unavailable, "Hyprland does not answer: #{ErrorSentence.reason(error)}"
          end
        end
      end
    end
  end
end
