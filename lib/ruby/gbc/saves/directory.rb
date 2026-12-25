# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # Where the saves of the user are: in the folder that the desktop has for the data of programs, which
      # XDG_DATA_HOME names. When it is not there, is empty, or is not an absolute path, it is ~/.local/share
      # (https://specifications.freedesktop.org/basedir/latest/).
      class Directory
        def initialize(environment = ENV)
          @environment = environment
        end

        # The save of a game has the name of its ROM file, as in other emulators.
        def path_for(rom_path)
          File.join(data_home, 'ruby-gbc', 'saves', "#{File.basename(rom_path, '.*')}.sav")
        end

        private

        def data_home
          chosen = @environment.fetch('XDG_DATA_HOME', '')

          File.absolute_path?(chosen) ? chosen : File.join(Dir.home, '.local', 'share')
        end
      end
    end
  end
end
