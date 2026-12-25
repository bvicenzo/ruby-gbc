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
        .tap { |rounds| ensure_same_output(rounds.flatten) }
    end

    private

    def measure_round(revisions)
      @workloads
        .product(@configurations, revisions)
        .map { |workload, configuration, revision| @process.measure(workload, configuration, revision) }
    end

    # Neither the pictures nor the sound depend on the JIT, and they are always those of the same buttons.
    def ensure_same_output(measurements)
      measurements.group_by { [it.workload, it.revision] }.each_value do |same_code|
        ensure_same(same_code, :digest, 'draw the same pictures')
        ensure_same(same_code, :sound_digest, 'make the same sound')
      end
    end

    def ensure_same(measurements, digest, what)
      expected = measurements.first
      other = measurements.find { |measurement| measurement.public_send(digest) != expected.public_send(digest) }
      return unless other

      other_output_message = "#{other.workload} did not always #{what} (#{other.revision}): " \
                             "#{expected.public_send(digest)} with #{expected.configuration}, " \
                             "and #{other.public_send(digest)} with #{other.configuration}"
      raise OtherOutput, other_output_message
    end
  end
end
