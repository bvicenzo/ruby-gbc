# frozen_string_literal: true

require 'json'

module CpuBenchmark
  Measurement = Data.define(:configuration, :variant, :machine_cycles, :speeds)

  # What one process measured: the speed of each run, and the machine cycles that every run takes. It goes to the
  # process that writes the table as a line of JSON.
  class Measurement
    def self.from_json(line) = new(**JSON.parse(line, symbolize_names: true))

    def to_json(*) = to_h.to_json(*)

    # The median, in millions of machine cycles a second.
    def speed = BenchmarkTools::Statistics.median(speeds)
  end
end
