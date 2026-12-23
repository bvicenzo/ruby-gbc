# frozen_string_literal: true

require 'zip'

module TestRoms
  # Builds small ZIP archives in memory, so that the harness' specs need neither the network nor fixtures.
  module TinyArchive
    # The bytes of an archive with the given files, a hash of path to content. A path ending in `/` is a folder.
    def self.build(files)
      Zip::OutputStream
        .write_buffer { |archive| files.each { |path, content| add(archive, path, content) } }
        .string
    end

    def self.add(archive, path, content)
      archive.put_next_entry(path)
      archive.write(content)
    end
    private_class_method :add
  end
end
