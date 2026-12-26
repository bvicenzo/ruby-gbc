# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # The states from which the previews start, in files. They can all be made again, so nothing that goes wrong
        # with one stops the list: one that cannot be read is as one that is not there.
        class PreviewFiles
          # `messages` gets what there is to say to who plays.
          def initialize(messages:, directory: Saves::Directory.new)
            @messages = messages
            @directory = directory
          end

          # The bytes, or nil.
          def read(rom_digest)
            File.binread(@directory.preview_path_for(rom_digest))
          rescue SystemCallError
            nil
          end

          def write(rom_digest, bytes)
            Saves::AtomicFile.new(@directory.preview_path_for(rom_digest)).write(bytes)
          rescue SystemCallError => error
            @messages.puts "the preview was not saved: #{error.class.new.message}"
          end
        end
      end
    end
  end
end
