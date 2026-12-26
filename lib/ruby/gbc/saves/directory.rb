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
        def path_for(rom_path) = @data_folder.path_of('saves', "#{name_of(rom_path)}.sav")

        # The state of a game in a slot. Each game has a folder.
        def state_path_for(rom_path, slot) = @data_folder.path_of('states', name_of(rom_path), "#{slot}.state")

        # The state from which the preview of a ROM starts. The name is what identifies the ROM, whatever its file is
        # called.
        def preview_path_for(rom_digest) = @data_folder.path_of('previews', "#{rom_digest}.state")

        private

        def name_of(rom_path) = File.basename(rom_path, '.*')
      end
    end
  end
end
