# frozen_string_literal: true

module CpuBenchmark
  # The name given is of no configuration.
  class UnknownConfiguration < Error; end

  # A process that was to measure did not.
  class FailedRun < Error; end

  # The ways of running Ruby. Every benchmark compares the first three.
  #
  # A JIT normally starts after the emulator has run interpreted for a while. With YJIT on from the start, a method that
  # reads a constant, and is called for the first time by code already compiled, may stay interpreted for good
  # (docs/benchmarks.md, "The JIT starts late"). The configurations "at start" are there to show how much that costs.
  module Configuration
    # The names of their modules in RubyVM. A Ruby may have been built without them.
    JITS = { 'yjit' => :YJIT, 'zjit' => :ZJIT }.freeze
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
      jit_module(name)&.enable
      running = JITS.keys.find { |jit| jit_module(jit)&.enabled? }
      return if running == JITS.keys.find { |jit| name.start_with?(jit) }

      raise FailedRun, "asked for #{name}, and Ruby runs with #{running || 'no JIT'}"
    end

    def self.jit_module(name)
      constant = JITS[name]
      RubyVM.const_get(constant) if constant && RubyVM.const_defined?(constant)
    end
    private_class_method :jit_module
  end
end
