# frozen_string_literal: true

require_relative '../spec/support/test_roms'
require_relative 'requested_rom'

namespace :test_roms do
  usage = "bundle exec rake test_roms:run ROM='blargg/cpu_instrs/individual/06-ld r,r.gb'"

  desc "Run a test ROM until it says whether it passed, on the DMG or, with MODEL=cgb, on the Color: #{usage}"
  task :run do
    RequestedRom.open(usage:, directory: TestRoms::DIRECTORY) do |_path, cartridge|
      cable = TestRoms::SerialText.new(output: $stdout)
      model_name = RequestedRom.model_name(default: Ruby::Gbc::Models::DMG)
      result = TestRoms::RomRun.new(cartridge, cable:, model_name:).result

      puts result.details unless result.details == cable.text
      abort "The ROM gave no answer in a minute of the console's time." if result.outcome == :no_answer
      abort 'The ROM did not pass.' unless result.passed?

      puts 'The ROM passed.'
    end
  end
end
