# frozen_string_literal: true

require 'digest'
require_relative '../lib/ruby/gbc'
require_relative 'rom_header_report'

namespace :rom do
  # The path comes from a variable, not from an argument in brackets, which rake splits at commas.
  desc "Print a ROM's header: bundle exec rake rom:header ROM='roms/game.gb'"
  task :header do
    rom = ENV.fetch('ROM', '')
    abort "Which ROM? bundle exec rake rom:header ROM='roms/game.gb'" if rom.empty?

    # Rake moved to the folder of the Rakefile, and the path is relative to the one where it was called.
    path = File.expand_path(rom, Rake.original_dir)
    header = Ruby::Gbc::Cartridge::Loader.from_file(path).header

    puts RomHeaderReport.new(header:, sha256: Digest::SHA256.file(path).hexdigest)
  rescue Ruby::Gbc::Cartridge::Error => error
    abort "#{path}: #{error.message}"
  rescue SystemCallError => error
    # The message of a new error of the same class is the sentence alone, without Ruby's internal function names.
    abort "#{path}: #{error.class.new.message}"
  end
end
