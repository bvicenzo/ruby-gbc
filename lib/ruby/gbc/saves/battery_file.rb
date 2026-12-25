# frozen_string_literal: true

require 'fileutils'
require 'tempfile'

module Ruby
  module Gbc
    module Saves
      # The RAM of a cartridge in a file: its bytes and nothing more, which is what other emulators read and write too.
      class BatteryFile
        UNSIGNED_BYTES = 'C*'

        def initialize(path)
          @path = path
        end

        # The bytes, or nil when there is no file yet. Raises InvalidSave when the file does not have `size` bytes.
        def read(size:)
          contents = File.binread(@path)
          return contents.bytes if contents.bytesize == size

          wrong_size = "#{@path} is not a save of this game: it has #{contents.bytesize} bytes, " \
                       "and the RAM of the cartridge #{size}"
          raise InvalidSave, wrong_size
        rescue Errno::ENOENT
          nil
        end

        # Writes everything or nothing. The bytes go to another file, which then takes the name of the save, so whatever
        # interrupts it leaves the old save or the new one, and never half of one.
        def write(bytes)
          target = File.exist?(@path) ? File.realpath(@path) : @path
          folder = File.dirname(target)
          FileUtils.mkdir_p(folder)
          Tempfile.create(File.basename(target), folder, binmode: true) do |file|
            file.write(bytes.pack(UNSIGNED_BYTES))
            file.fsync
            File.rename(file.path, target)
          end
        end
      end
    end
  end
end
