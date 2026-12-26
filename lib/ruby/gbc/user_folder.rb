# frozen_string_literal: true

module Ruby
  module Gbc
    # A folder of the user for the files of this program, inside one that the desktop has for a kind of file. Who inherits
    # from it names the VARIABLE of the environment that says where that one is, and the USUAL place in the home folder,
    # for when the variable is not there, is empty, or is not an absolute path
    # (https://specifications.freedesktop.org/basedir/latest/). It is outside the core, as all that knows the disk.
    class UserFolder
      NAME = 'ruby-gbc'

      def initialize(environment = ENV)
        @environment = environment
      end

      # The path of what is inside it, by the names of the folders and of the file.
      def path_of(*names) = File.join(folder_of_the_desktop, NAME, *names)

      private

      def folder_of_the_desktop
        chosen = @environment.fetch(self.class::VARIABLE, '')

        File.absolute_path?(chosen) ? chosen : File.join(Dir.home, *self.class::USUAL)
      end
    end
  end
end
