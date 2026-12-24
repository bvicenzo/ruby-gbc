# frozen_string_literal: true

require_relative '../lib/ruby/gbc'

# The ROM that a rake task works on. Its path comes from the variable ROM, and not from an argument in brackets, which
# rake splits at commas.
module RequestedRom
  # Gives the path and the cartridge to the block. `usage` is an example of the task's command, for whoever forgets the
  # ROM. What is wrong with the ROM, found here or in the block, ends the task with one sentence.
  def self.open(usage:)
    path = path_of_rom(usage)

    yield path, load_cartridge(path)
  rescue Ruby::Gbc::Error => error
    abort "#{path}: #{error.message}"
  rescue Errno::EPIPE
    # Who was reading the output, such as `head`, has read enough.
  end

  def self.path_of_rom(usage)
    rom = ENV.fetch('ROM', '')
    abort "Which ROM? #{usage}" if rom.empty?

    # Rake moved to the folder of the Rakefile, and the path is relative to the one where it was called.
    File.expand_path(rom, Rake.original_dir)
  end
  private_class_method :path_of_rom

  def self.load_cartridge(path)
    Ruby::Gbc::Cartridge::Loader.from_file(path)
  rescue SystemCallError => error
    # The message of a new error of the same class is the sentence alone, without Ruby's internal function names.
    abort "#{path}: #{error.class.new.message}"
  end
  private_class_method :load_cartridge
end
