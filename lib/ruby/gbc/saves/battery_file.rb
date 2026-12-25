# frozen_string_literal: true

require 'fileutils'
require 'tempfile'

module Ruby
  module Gbc
    module Saves
      # What a battery keeps, in a file, as in other emulators: the bytes of the RAM, and after them those of the clock
      # when the cartridge has one (`ClockRecord`).
      class BatteryFile
        UNSIGNED_BYTES = 'C*'
        # Of the file that is written before it takes the name of the save.
        TEMPORARY_PREFIX = 'save'
        PERMISSION_BITS = 0o7777
        # What a program asks for a new file, from which the system takes what the user does not want to give.
        EVERYBODY_READS_AND_WRITES = 0o666

        attr_reader :path

        def initialize(path)
          @path = path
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
        def ensure_writable
          FileUtils.mkdir_p(File.dirname(@path))
          raise Errno::EACCES, @path unless File.writable?(File.dirname(target))
        end

        # Writes everything or nothing. The bytes go to another file, which then takes the name of the save, so whatever
        # interrupts it leaves the old save or the new one, and never half of one. The errors have the name of the save,
        # and not that of the other file.
        def write(bytes)
          FileUtils.mkdir_p(File.dirname(@path))
          Tempfile.create(TEMPORARY_PREFIX, File.dirname(target), binmode: true) do |file|
            file.write(bytes.pack(UNSIGNED_BYTES))
            file.chmod(permissions)
            file.fsync
            File.rename(file.path, target)
          end
        rescue SystemCallError => error
          raise error.class, @path
        end

        private

        # The save may be a link to another file, which is then the one to write.
        def target = File.symlink?(@path) ? File.realpath(@path) : @path

        # A new save is for whom any new file of the user is, and an old one stays as it was.
        def permissions
          return File.stat(target).mode & PERMISSION_BITS if File.exist?(target)

          EVERYBODY_READS_AND_WRITES & ~File.umask
        end
      end
    end
  end
end
