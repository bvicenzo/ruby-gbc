# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # What a battery keeps, in a file, as in other emulators: the bytes of the RAM, and after them those of the clock
      # when the cartridge has one (`ClockRecord`).
      class BatteryFile
        UNSIGNED_BYTES = 'C*'

        attr_reader :path

        def initialize(path)
          @path = path
          @file = AtomicFile.new(path)
        end

        # The bytes, or nil when there is no file yet. `size` is that of the RAM, and `clock_sizes` are those that what
        # comes after it may have. Raises InvalidSave when the file has another size, and when it is a link to nowhere:
        # the save may be on a disk that is not connected.
        def read(size:, clock_sizes: NoClockRecord::SIZES)
          contents = File.binread(@path)
          return contents.bytes if clock_sizes.include?(contents.bytesize - size)

          good_sizes = clock_sizes.map { |clock_size| size + clock_size }.join(' or ')
          wrong_size = "#{@path} is not a save of this game: it has #{contents.bytesize} bytes, and should have " \
                       "#{good_sizes}"
          raise InvalidSave, wrong_size
        rescue Errno::ENOENT
          return unless File.symlink?(@path)

          raise InvalidSave, "#{@path} is a link to #{File.readlink(@path)}, which is not there"
        end

        # Raises Ruby's own SystemCallError when `write` would. It creates the folder, but no file.
        def ensure_writable = @file.ensure_writable

        # Writes everything or nothing. Raises Ruby's own SystemCallError.
        def write(bytes) = @file.write(bytes.pack(UNSIGNED_BYTES))
      end
    end
  end
end
