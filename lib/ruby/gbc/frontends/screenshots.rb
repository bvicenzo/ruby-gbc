# frozen_string_literal: true

require_relative 'png'

module Ruby
  module Gbc
    module Frontends
      # Saves pictures while a game is played, each in a file of its own.
      class Screenshots
        # Down to the millisecond, so that two pictures never have the same name.
        TIME_IN_NAME = '%Y%m%d-%H%M%S-%L'

        # `name` starts the name of every file.
        def initialize(name:, directory: Dir.pwd, clock: Time.method(:now))
          @name = name
          @directory = directory
          @clock = clock
        end

        # Gives the path of the file. Raises Ruby's own SystemCallError when it cannot be written.
        def save(frame_buffer)
          path = File.join(@directory, "#{@name}-#{@clock.call.strftime(TIME_IN_NAME)}.png")
          File.binwrite(path, Png.encode(frame_buffer))
          path
        end
      end
    end
  end
end
