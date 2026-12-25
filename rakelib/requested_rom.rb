# frozen_string_literal: true

require_relative '../lib/ruby/gbc'

# The ROM that a rake task works on. Its path comes from the variable ROM, and not from an argument in brackets, which
# rake splits at commas.
module RequestedRom
  # Gives the path and the cartridge to the block. `usage` is an example of the task's command, for whoever forgets the
  # ROM. A relative path starts from `directory`: when nobody says, the folder where rake was called, and not that of
  # the Rakefile, where rake moves to. What is wrong with the ROM, found here or in the block, ends the task with one
  # sentence.
  def self.open(usage:, directory: Rake.original_dir)
    path = path_of_rom(usage, directory)

    yield path, load_cartridge(path)
  rescue Ruby::Gbc::Error => error
    abort "#{path}: #{error.message}"
  rescue Errno::EPIPE
    # Who was reading the output, such as `head`, has read enough.
  end

  # The name of the console that the variable MODEL asks for, or `default`.
  def self.model_name(default: nil)
    name = ENV.fetch('MODEL', default)
    return name if name.nil? || Ruby::Gbc::Models::NAMES.include?(name)

    abort "MODEL is one of these: #{Ruby::Gbc::Models::NAMES.join(', ')}"
  end

  def self.path_of_rom(usage, directory)
    rom = ENV.fetch('ROM', '')
    abort "Which ROM? #{usage}" if rom.empty?

    File.expand_path(rom, directory)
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
