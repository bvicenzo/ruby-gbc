# frozen_string_literal: true

module FrameBenchmark
  # A section of docs/benchmarks.md that compares the code of now with that of before.
  class ComparisonReport
    HEADER = <<~MARKDOWN
      | Workload | Configuration | Frames a second | 99% of the frames within | Slowest with the JIT | Change | By round | Pictures | Sound |
      |---|---|---:|---:|---:|---:|---|---|---|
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
      @rounds.flatten.group_by { [it.workload, it.configuration] }.map do |names, measurements|
        before, now = measurements.partition { |measurement| measurement.revision == Revision::BEFORE }

        "| #{[*names, *numbers(before, now), *changes(before, now), *outputs(before, now)].join(' | ')} |\n"
      end
    end

    def numbers(before, now)
      speeds = medians(before, now, &:frames_per_second).map { |speed| format('%.1f', speed) }
      slow_frames = %i[slow_frame slowest_jit_frame].map do |statistic|
        milliseconds = medians(before, now, &statistic).map { |seconds| format('%.1f', seconds * Report::MILLISECONDS) }

        "#{milliseconds.join(' → ')} ms"
      end

      [speeds.join(' → '), *slow_frames]
    end

    def medians(*sides, &) = sides.map { |side| BenchmarkTools::Statistics.median(side.map(&)) }

    # How much faster than the code of before, in the same round, the code of now was.
    def changes(before, now)
      changes = before.zip(now).map do |old, new|
        ((new.frames_per_second / old.frames_per_second) - 1) * BenchmarkTools::Statistics::PERCENT
      end

      [signed(BenchmarkTools::Statistics.median(changes)), changes.map { |change| signed(change) }.join(', ')]
    end

    # Whether the pictures and the sound are the same. A fidelity fix changes them on purpose, and an optimisation never
    # does.
    def outputs(before, now)
      %i[digest sound_digest].map do |digest|
        digests = [before, now].map { |measurements| measurements.first.public_send(digest) }
        next 'not known' if digests.any?(&:nil?)

        digests.uniq.one? ? 'the same' : '**others**'
      end
    end

    def signed(percentage) = format('%+.1f%%', percentage)
  end
end
