# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # Finds the games of a folder. It reads only their headers, so it is fast, and does not know yet whether they
        # can be played: the preview finds that out.
        class RomList
          EXTENSIONS = %w[.gb .gbc].freeze
          # The systems hide files that start like this. Some of macOS have the names of others, and are no games.
          HIDDEN = '.'

          def initialize(folder, directory: Saves::Directory.new)
            @folder = folder
            @directory = directory
          end

          # By title. Raises Ruby's own SystemCallError when the folder cannot be read.
          def roms
            paths = Dir.children(@folder).select { |name| game?(name) }.map { |name| File.join(@folder, name) }

            paths.select { |path| File.file?(path) }.map { |path| rom(path) }.sort_by { |rom| [rom.title, rom.path] }
          end

          private

          def game?(name) = EXTENSIONS.include?(File.extname(name).downcase) && !name.start_with?(HIDDEN)

          def rom(path)
            header = header_of(path)
            file_name = Screens::PixelFont.printable(File.basename(path, '.*'))
            title = Screens::PixelFont.printable(header&.title.to_s).strip

            Rom.new(
              path:,
              title: title.empty? ? file_name : title,
              file_name:,
              cgb_support: header&.cgb_support,
              has_save: File.file?(@directory.path_for(path)),
              has_states: !Saves::StateFiles.new(directory: @directory, rom_path: path).last_written.nil?
            )
          end

          # Or nil, when there is none that we can read.
          def header_of(path)
            Cartridge::Header.parse(File.binread(path, Cartridge::Header::SIZE).to_s)
          rescue Gbc::Error, SystemCallError
            nil
          end
        end
      end
    end
  end
end
