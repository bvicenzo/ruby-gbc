# frozen_string_literal: true

require 'fileutils'
require 'tempfile'

module Ruby
  module Gbc
    module Saves
      # A file that is written whole or not at all. The bytes go to another file, which then takes its name, so whatever
      # interrupts it leaves the old one or the new one, and never half of one.
      class AtomicFile
        # Of the file that is written before it takes the name.
        TEMPORARY_PREFIX = 'save'
        PERMISSION_BITS = 0o7777
        # What a program asks for a new file, from which the system takes what the user does not want to give.
        EVERYBODY_READS_AND_WRITES = 0o666

        attr_reader :path

        def initialize(path)
          @path = path
        end

        # Raises Ruby's own SystemCallError when `write` would. It creates the folder, but no file.
        def ensure_writable
          FileUtils.mkdir_p(File.dirname(@path))
          raise Errno::EACCES, @path unless File.writable?(File.dirname(target))
        end

        # `bytes` is a String. The errors, Ruby's own SystemCallError, have the name of this file, and not that of the
        # other.
        def write(bytes)
          FileUtils.mkdir_p(File.dirname(@path))
          Tempfile.create(TEMPORARY_PREFIX, File.dirname(target), binmode: true) do |file|
            file.write(bytes)
            file.chmod(permissions)
            file.fsync
            File.rename(file.path, target)
          end
        rescue SystemCallError => error
          raise error.class, @path
        end

        private

        # It may be a link to another file, which is then the one to write.
        def target = File.symlink?(@path) ? File.realpath(@path) : @path

        # A new file is for whom any new file of the user is, and an old one stays as it was.
        def permissions
          return File.stat(target).mode & PERMISSION_BITS if File.exist?(target)

          EVERYBODY_READS_AND_WRITES & ~File.umask
        end
      end
    end
  end
end
