# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # What the name of a file says of a game: its name, and apart from it the tags, which are in brackets, such as
        # `(USA)`. Both are ready to be written (`Screens::PixelFont.printable`).
        RomName = Data.define(:name, :tags)

        class RomName
          TAG = /\([^)]*\)|\[[^\]]*\]/

          # When there is nothing but tags, they are the name.
          def self.of(path)
            file_name = Screens::PixelFont.printable(File.basename(path, '.*')).strip
            name = file_name.gsub(TAG, ' ').split.join(' ')
            return new(name: file_name, tags: '') if name.empty?

            new(name:, tags: file_name.scan(TAG).join(' '))
          end
        end
      end
    end
  end
end
