# frozen_string_literal: true

module TestRoms
  # A path that no package lists: a mistake in a spec, never a file to fetch.
  class UnknownFileError < StandardError; end

  # What the tag `test_rom:` needs to know: which of the files a spec declares cannot be used, and where a file is.
  class Requirement
    FETCH_COMMAND = 'bundle exec rake test_roms:fetch'

    def initialize(manifest:, directory:)
      @manifest = manifest
      @directory = directory
    end

    # Why the files cannot be used, or nil when all of them are there and intact.
    def skip_reason(paths)
      unavailable_paths = paths.reject { |path| available?(path) }
      return if unavailable_paths.empty?

      "Test ROMs missing or damaged (#{unavailable_paths.join(', ')}): run `#{FETCH_COMMAND}`"
    end

    def path_of(path) = File.join(@directory, path)

    private

    # While some package is not fetched, a path no list has may belong to it.
    def available?(path)
      checksums = package_checksums.compact.detect { |list| list.listed?(path) }
      return checksums.intact?(path, @directory) if checksums
      return false if package_checksums.any?(&:nil?)

      raise UnknownFileError, "No package of the manifest has the file #{path}"
    end

    # Read once for the whole suite: the list of the ROMs alone has 5100 lines.
    def package_checksums
      @package_checksums ||= @manifest.packages.map { |package| package.checksums_in(@directory) }
    end
  end
end
