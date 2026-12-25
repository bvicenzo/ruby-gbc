# frozen_string_literal: true

require_relative 'cpu_trace_report'
require_relative 'requested_rom'

namespace :cpu do
  usage = "bundle exec rake cpu:trace ROM='roms/game.gb' COUNT=10"

  desc "Print the state of the CPU before each of the first instructions of a ROM; MODEL=dmg or cgb insists: #{usage}"
  task :trace do
    RequestedRom.open(usage:) do |_path, cartridge|
      model = Ruby::Gbc::Models.choose(cartridge.header, RequestedRom.model_name)
      CpuTraceReport.new(cartridge:, model:, count: CpuTraceReport.requested_count(usage:)).print
    end
  end
end
