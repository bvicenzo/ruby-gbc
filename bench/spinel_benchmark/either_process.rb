# frozen_string_literal: true

module SpinelBenchmark
  # Runs the same measurement with Ruby or compiled, as the name of the configuration says, so that both go in turns in
  # the same rounds.
  class EitherProcess
    COMPILED_PREFIX = 'spinel'

    def initialize(ruby:, compiled:)
      @ruby = ruby
      @compiled = compiled
    end

    def prepare(configurations)
      configurations.each { |configuration| @compiled.prepare(configuration) if compiled?(configuration) }
    end

    def last_line(configuration, *)
      process = compiled?(configuration) ? @compiled : @ruby

      process.last_line(configuration, *)
    end

    private

    def compiled?(configuration) = configuration.start_with?(COMPILED_PREFIX)
  end
end
