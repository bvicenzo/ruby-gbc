# frozen_string_literal: true

require_relative '../data_folder'

module Ruby
  module Gbc
    module Saves
      # Where the saves of the user are.
      class Directory
        def initialize(environment = ENV)
          @data_folder = DataFolder.new(environment)
        end

        # The save of a game has the name of its ROM file, as in other emulators.
        def path_for(rom_path) = @data_folder.path_of('saves', "#{File.basename(rom_path, '.*')}.sav")
      end
    end
  end
end
