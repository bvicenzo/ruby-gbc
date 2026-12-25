# frozen_string_literal: true

module CpuBenchmark
  # Measures each variant in a process of its own.
  class MeasuringProcess
    SCRIPT = File.expand_path('../cpu.rb', __dir__)

    def initialize(runs:, process: BenchmarkTools::RubyProcess.new(SCRIPT))
      @runs = runs
      @process = process
    end

    def measure(configuration, variant)
      Measurement.from_json(@process.last_line(configuration, variant, @runs.to_s))
    end
  end
end
