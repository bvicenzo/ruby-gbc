# frozen_string_literal: true

require 'digest'
require_relative 'requested_rom'
require_relative 'rom_header_report'

namespace :rom do
  usage = "bundle exec rake rom:header ROM='roms/game.gb'"

  desc "Print a ROM's header: #{usage}"
  task :header do
    RequestedRom.open(usage:) do |path, cartridge|
      puts RomHeaderReport.new(header: cartridge.header, sha256: Digest::SHA256.file(path).hexdigest)
    end
  end
end
