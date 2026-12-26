# frozen_string_literal: true

module Ruby
  module Gbc
    # Where the files of the user are: in the folder that the desktop has for the data of programs, which XDG_DATA_HOME
    # names. When it is not there, is empty, or is not an absolute path, it is ~/.local/share
    # (https://specifications.freedesktop.org/basedir/latest/). It is outside the core, as all that knows the disk.
    class DataFolder
      NAME = 'ruby-gbc'

      def initialize(environment = ENV)
        @environment = environment
      end

      # The path of what is inside it, by the names of the folders and of the file.
      def path_of(*names) = File.join(data_home, NAME, *names)

      private

      def data_home
        chosen = @environment.fetch('XDG_DATA_HOME', '')

        File.absolute_path?(chosen) ? chosen : File.join(Dir.home, '.local', 'share')
      end
    end
  end
end
