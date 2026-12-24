# frozen_string_literal: true

require 'zip'

module TestRoms
  # A source delivered something other than what the manifest expects.
  class InvalidContentError < StandardError; end

  # The files of a ZIP archive held in memory. The only part of the harness that knows the gem `rubyzip`
  # (docs/architecture.md, decision 19).
  class ZipArchive
    # Any absolute folder does: it only shows whether a path stays inside the folder it is joined to.
    DESTINATION = '/destination/'

    # Only the files under `root`, a path ending in `/`, are read, and their paths start from it.
    def initialize(content, root: '')
      @content = content
      @root = root
    end

    # A hash of path to content, in the archive's order. Folders are left out.
    def files
      # rubyzip takes an empty content for a new archive and fails with a TypeError.
      raise InvalidContentError, 'not a ZIP archive: it is empty' if @content.empty?

      entries_by_path.transform_values { |entry| entry.get_input_stream.read }
    rescue Zip::Error => error
      raise InvalidContentError, "not a ZIP archive that can be read: #{error.message}"
    end

    # The lines of one file, read as they are asked for: the largest reference log has 550 MB unpacked.
    def lines_of(path)
      log = entries_by_path.fetch(path).get_input_stream

      Enumerator.produce { log.gets(chomp: true) || raise(StopIteration) }
    end

    private

    def entries_by_path
      Zip::File
        .open_buffer(@content)
        .select { |entry| entry.file? && entry.name.start_with?(@root) }
        .to_h { |entry| [safe_path(entry), entry] }
    end

    # rubyzip hands over the names as they are, and a name such as `../file` would be written outside the folder.
    # `File.absolute_path` takes a leading `~` as part of the name, as writing the file does; `expand_path` does not.
    def safe_path(entry)
      raise InvalidContentError, "the file name #{entry.name.inspect} has a null byte" if entry.name.include?("\0")

      path = entry.name.delete_prefix(@root).force_encoding(Encoding::UTF_8)
      return path if File.absolute_path(path, DESTINATION).start_with?(DESTINATION)

      raise InvalidContentError, "#{entry.name} would be written outside the destination folder"
    end
  end
end
