# frozen_string_literal: true

require_relative '../data_folder'

module Ruby
  module Gbc
    class CommandLine
      # Where the boot ROMs of the user are, if there are any. The names are those that SameBoy's build gives to its own
      # (https://github.com/LIJI32/SameBoy/tree/master/BootROMs).
      class BootRomFolder
        NAMES = { Dmg => 'dmg_boot.bin', Cgb => 'cgb_boot.bin' }.freeze

        def initialize(environment = ENV)
          @data_folder = DataFolder.new(environment)
        end

        # The file for a model, or nil when it is not there. The two modes of the Color have the same.
        def find(model)
          path = @data_folder.path_of('boot-roms', NAMES.fetch(model.when_turned_on))

          path if File.file?(path)
        end
      end
    end
  end
end
