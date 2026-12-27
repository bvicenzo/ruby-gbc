# frozen_string_literal: true

# The community's test programs, CPU cases and reference logs, fetched from pinned versions and verified by checksum.
# They are never committed (docs/test-roms.md).
module TestRoms
  MANIFEST_FILE = File.expand_path('../fixtures/test_roms.yml', __dir__)

  def self.manifest = Manifest.load(MANIFEST_FILE)

  # What the tag `test_rom:` of the suite checks.
  def self.requirement = Requirement.new(manifest:, directory: DIRECTORY)
end

require_relative 'test_roms/directory'
require_relative 'test_roms/rom_result'
require_relative 'test_roms/checksums'
require_relative 'test_roms/zip_archive'
require_relative 'test_roms/downloader'
require_relative 'test_roms/sources'
require_relative 'test_roms/archive_package'
require_relative 'test_roms/file_package'
require_relative 'test_roms/manifest'
require_relative 'test_roms/fetcher'
require_relative 'test_roms/requirement'
require_relative 'test_roms/serial_text'
require_relative 'test_roms/cartridge_ram_text'
require_relative 'test_roms/high_ram_value'
require_relative 'test_roms/register_values'
require_relative 'test_roms/rom_run'
require_relative 'test_roms/rom_family'
require_relative 'test_roms/log_comparison'
require_relative 'test_roms/picture_colours'
require_relative 'test_roms/picture_comparison'
require_relative 'test_roms/clock_test'
require_relative 'test_roms/screen_text'
require_relative 'test_roms/gambatte_run'
require_relative 'test_roms/report'
