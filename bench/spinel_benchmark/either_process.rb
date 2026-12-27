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

    def last_line(configuration, *)
      process = configuration.start_with?(COMPILED_PREFIX) ? @compiled : @ruby

      process.last_line(configuration, *)
    end
  end
end
