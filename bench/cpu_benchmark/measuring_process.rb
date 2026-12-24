# frozen_string_literal: true

require 'open3'
require 'rbconfig'

module CpuBenchmark
  # Measures in a new process, so that no code compiled or replaced for one measurement is there for the next.
  class MeasuringProcess
    SCRIPT = File.expand_path('../cpu.rb', __dir__)
    # Whoever calls us may have chosen a JIT for itself.
    NO_INHERITED_JIT = { 'RUBYOPT' => nil, 'RUBY_YJIT_ENABLE' => nil, 'RUBY_ZJIT_ENABLE' => nil }.freeze

    def initialize(runs:, script: SCRIPT)
      @runs = runs
      @script = script
    end

    def measure(configuration, variant)
      ruby = [RbConfig.ruby, *Configuration.flags(configuration)]
      output, status = Open3.capture2(NO_INHERITED_JIT, *ruby, @script, configuration, variant, @runs.to_s)
      raise FailedRun, "the benchmark failed for #{variant}, with #{configuration}" unless status.success?

      Measurement.from_json(output.lines.last)
    end
  end
end
