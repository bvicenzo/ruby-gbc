# frozen_string_literal: true

module CpuBenchmark
  # The name given is of no configuration.
  class UnknownConfiguration < Error; end

  # A process that was to measure did not.
  class FailedRun < Error; end

  # The ways of running Ruby. Every benchmark compares the first three.
  #
  # A JIT normally starts after the emulator has run interpreted for a while. When a method that reads a constant is
  # called for the first time by code that is already compiled, the JIT gives up on it, and from then on it runs
  # interpreted (docs/benchmarks.md, "The JIT starts late"). The configurations "at start" are there to show how much
  # that costs.
  module Configuration
    JITS = { 'yjit' => RubyVM::YJIT, 'zjit' => RubyVM::ZJIT }.freeze
    FLAGS = {
      'interpreter' => [],
      'yjit' => [],
      'zjit' => [],
      'yjit at start' => ['--yjit'],
      'zjit at start' => ['--zjit']
    }.freeze
    COMPARED = %w[interpreter yjit zjit].freeze

    # What Ruby needs in its command line.
    def self.flags(name)
      FLAGS.fetch(name) do
        raise UnknownConfiguration, "there is no configuration #{name.inspect}; there are #{FLAGS.keys.join(', ')}"
      end
    end

    # Starts the JIT, if it is one that starts now, and makes sure that Ruby runs as it was asked to.
    def self.start_jit(name)
      JITS[name]&.enable
      running = JITS.keys.find { |jit| JITS.fetch(jit).enabled? }
      return if running == JITS.keys.find { |jit| name.start_with?(jit) }

      raise FailedRun, "asked for #{name}, and Ruby runs with #{running || 'no JIT'}"
    end
  end
end
