# frozen_string_literal: true

require_relative '../lib/ruby/gbc'

# The ROM that a rake task works on. Its path comes from the variable ROM, and not from an argument in brackets, which
# rake splits at commas.
module RequestedRom
  # Gives the path and the cartridge to the block. `usage` is an example of the task's command, for whoever forgets the
  # ROM. An error about the ROM, here or in the block, ends the task with one sentence.
  def self.open(usage:)
    rom = ENV.fetch('ROM', '')
    abort "Which ROM? #{usage}" if rom.empty?

    # Rake moved to the folder of the Rakefile, and the path is relative to the one where it was called.
    path = File.expand_path(rom, Rake.original_dir)

    yield path, Ruby::Gbc::Cartridge::Loader.from_file(path)
  rescue Ruby::Gbc::Error => error
    abort "#{path}: #{error.message}"
  rescue SystemCallError => error
    # The message of a new error of the same class is the sentence alone, without Ruby's internal function names.
    abort "#{path}: #{error.class.new.message}"
  end
end
