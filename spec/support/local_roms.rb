# frozen_string_literal: true

# Dumps of the user's own cartridges, kept in roms/ and never committed (CLAUDE.md, ROMs).
module LocalRoms
  DIRECTORY = File.expand_path('../../roms', __dir__)

  # What the tag `local_rom:` needs to know: which of the dumps a spec declares are absent, always all of them in CI, and
  # where a dump is.
  class Requirement
    def initialize(directory: DIRECTORY)
      @directory = directory
    end

    # Why the dumps cannot be used, or nil when all of them are there.
    def skip_reason(names)
      absent_paths = names.map { |name| path_of(name) }.reject { |path| File.file?(path) }
      return if absent_paths.empty?

      "Local ROMs absent (#{absent_paths.join(', ')}): place dumps of your own cartridges there, never committed"
    end

    def path_of(name) = File.join(@directory, name)
  end
end
