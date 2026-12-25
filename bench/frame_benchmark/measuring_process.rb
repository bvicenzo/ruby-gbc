# frozen_string_literal: true

module FrameBenchmark
  # Measures each workload in a process of its own, which loads the emulator from the folder of the revision.
  class MeasuringProcess
    SCRIPT = File.expand_path('../frames.rb', __dir__)

    def initialize(process = BenchmarkTools::RubyProcess.new(SCRIPT))
      @process = process
    end

    def measure(workload, configuration, revision)
      Measurement.from_json(@process.last_line(configuration, workload.name, revision.name, revision.root))
    end
  end
end
