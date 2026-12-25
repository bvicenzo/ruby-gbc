# frozen_string_literal: true

module FrameBenchmark
  # Measures every workload several times. When there are two revisions of the code, they go in turns, and every second
  # round goes the other way, so that a computer that gets slower as it heats up does not favour the one that comes
  # first.
  class Rounds
    def initialize(workloads:, configurations:, revisions:, count:, process: MeasuringProcess.new)
      @workloads = workloads
      @configurations = configurations
      @revisions = revisions
      @count = count
      @process = process
    end

    # A list for each round.
    def measurements
      Array.new(@count) { |round| measure_round(round.even? ? @revisions : @revisions.reverse) }
        .tap { |rounds| ensure_same_pictures(rounds.flatten) }
    end

    private

    def measure_round(revisions)
      @workloads
        .product(@configurations, revisions)
        .map { |workload, configuration, revision| @process.measure(workload, configuration, revision) }
    end

    # The pictures do not depend on the JIT, and are always those of the same buttons.
    def ensure_same_pictures(measurements)
      measurements.group_by { [it.workload, it.revision] }.each_value do |same_code|
        expected = same_code.first
        other = same_code.find { |measurement| measurement.digest != expected.digest }
        next unless other

        other_pictures_message = "#{other.workload} did not always draw the same pictures (#{other.revision}): " \
                                 "#{expected.digest} with #{expected.configuration}, " \
                                 "and #{other.digest} with #{other.configuration}"
        raise OtherPictures, other_pictures_message
      end
    end
  end
end
