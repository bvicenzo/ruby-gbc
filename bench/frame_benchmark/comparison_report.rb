# frozen_string_literal: true

module FrameBenchmark
  # A section of docs/benchmarks.md that compares the code of now with that of before.
  class ComparisonReport
    HEADER = <<~MARKDOWN
      | Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures |
      |---|---|---:|---:|---:|---|---|
    MARKDOWN

    # `rounds` has a list of measurements for each round, with both revisions in it.
    def initialize(rounds, title:, conditions:)
      @rounds = rounds
      @title = title
      @conditions = conditions
    end

    def to_markdown = "### #{@title}\n\n#{@conditions}\n\n#{HEADER}#{rows.join}"

    private

    def rows
      @rounds.flatten.group_by { |one| [one.workload, one.configuration] }.map do |names, measurements|
        before, now = measurements.partition { |measurement| measurement.revision == Revision::BEFORE }

        "| #{[*names, *numbers(before, now), *changes(before, now), pictures(before, now)].join(' | ')} |\n"
      end
    end

    def numbers(before, now)
      speeds = medians(before, now, &:frames_per_second).map { |speed| format('%.1f', speed) }
      slow_frames = medians(before, now, &:slow_frame).map { |seconds| format('%.1f', seconds * Report::MILLISECONDS) }

      [speeds.join(' → '), "#{slow_frames.join(' → ')} ms"]
    end

    def medians(*sides, &) = sides.map { |side| BenchmarkTools::Statistics.median(side.map(&)) }

    # How much faster than the code of before, in the same round, the code of now was.
    def changes(before, now)
      changes = before.zip(now).map do |old, new|
        ((new.frames_per_second / old.frames_per_second) - 1) * BenchmarkTools::Statistics::PERCENT
      end

      [signed(BenchmarkTools::Statistics.median(changes)), changes.map { |change| signed(change) }.join(', ')]
    end

    # A fidelity fix changes them on purpose, and an optimisation never does.
    def pictures(before, now) = before.first.digest == now.first.digest ? 'the same' : '**others**'

    def signed(percentage) = format('%+.1f%%', percentage)
  end
end
