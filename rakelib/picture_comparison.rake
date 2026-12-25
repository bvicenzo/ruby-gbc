# frozen_string_literal: true

require_relative '../spec/support/test_roms'
require_relative 'requested_rom'

namespace :test_roms do
  usage = "bundle exec rake test_roms:compare ROM='blargg/halt_bug.gb'"

  desc "Compare the screen of a test ROM with the picture that its suite expects: #{usage}"
  task :compare do
    RequestedRom.open(usage:, directory: TestRoms::DIRECTORY) do |path, _cartridge|
      comparison = TestRoms::PictureComparison.of(path, model_name: RequestedRom.model_name)
      difference = comparison.difference
      puts comparison.save('tmp/pictures')
      abort difference if difference

      puts 'identical'
    end
  rescue TestRoms::PictureError => error
    abort error.message
  end
end
