# frozen_string_literal: true

module CpuBenchmark
  # Measures every variant several times, in turns. Every second round goes the other way, so that a computer that gets
  # slower as it heats up does not favour the ones that come first.
  class Rounds
    def initialize(configurations:, variants:, count:, process:)
      @configurations = configurations
      @variants = variants
      @count = count
      @process = process
    end

    # A list for each round.
    def measurements
      Array.new(@count) { |round| measure_round(round.even? ? @variants : @variants.reverse) }
        .tap { |rounds| ensure_same_work(rounds.flatten) }
    end

    private

    def measure_round(variants)
      @configurations.product(variants).map { |configuration, variant| @process.measure(configuration, variant) }
    end

    # The emulated time does not depend on how the code is written.
    def ensure_same_work(measurements)
      expected = measurements.first
      other = measurements.find { |measurement| measurement.machine_cycles != expected.machine_cycles }
      return unless other

      different_work_message = "#{other.variant} took #{other.machine_cycles} machine cycles, " \
                               "and #{expected.variant} #{expected.machine_cycles}"
      raise BrokenVariant, different_work_message
    end
  end
end
