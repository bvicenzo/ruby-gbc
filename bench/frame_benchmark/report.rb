# frozen_string_literal: true

module FrameBenchmark
  # A section of docs/benchmarks.md: the conditions, and a table with a line for each workload and configuration.
  class Report
    # The console draws 4 194 304 dots a second, and a frame has 70 224: https://gbdev.io/pandocs/Rendering.html
    REAL_SPEED = 4_194_304 / 70_224.0
    # Enough of the digest to tell two runs apart.
    SHOWN_DIGITS = 12
    MILLISECONDS = 1_000

    HEADER = <<~MARKDOWN
      | Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Digest |
      |---|---|---:|---:|---:|---:|---|
    MARKDOWN

    # `rounds` has a list of measurements for each round.
    def initialize(rounds, title:, conditions:)
      @rounds = rounds
      @title = title
      @conditions = conditions
    end

    def to_markdown = "### #{@title}\n\n#{@conditions}\n\n#{HEADER}#{rows.join}"

    private

    def rows
      @rounds.flatten.group_by { |one| [one.workload, one.configuration] }.map do |names, measurements|
        "| #{[*names, *numbers(measurements), "`#{measurements.first.digest[...SHOWN_DIGITS]}`"].join(' | ')} |\n"
      end
    end

    def numbers(measurements)
      speeds = measurements.map(&:frames_per_second)
      speed = BenchmarkTools::Statistics.median(speeds)
      slow_frame = BenchmarkTools::Statistics.median(measurements.map(&:slow_frame))

      [
        format('%.1f', speed),
        format('%.0f%%', speed / REAL_SPEED * BenchmarkTools::Statistics::PERCENT),
        format('%.1f%%', BenchmarkTools::Statistics.spread(speeds)),
        format('%.1f ms', slow_frame * MILLISECONDS)
      ]
    end
  end
end
