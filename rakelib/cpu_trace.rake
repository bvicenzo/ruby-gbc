# frozen_string_literal: true

require_relative 'cpu_trace_report'
require_relative 'requested_rom'

namespace :cpu do
  usage = "bundle exec rake cpu:trace ROM='roms/game.gb' COUNT=10"

  desc "Print the state of the CPU before each of the first instructions of a ROM: #{usage}"
  task :trace do
    RequestedRom.open(usage:) do |_path, cartridge|
      CpuTraceReport.new(cartridge:, count: CpuTraceReport.requested_count(usage:)).print
    end
  end
end
