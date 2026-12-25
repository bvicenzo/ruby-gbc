# frozen_string_literal: true

module CpuBenchmark
  # A section of docs/benchmarks.md: the conditions, and a table with a line for each configuration and variant.
  class Report
    # The console's CPU in normal speed, in millions of machine cycles a second. A machine cycle is 4 dots:
    # https://gbdev.io/pandocs/Rendering.html
    REAL_SPEED = 4_194_304 / 4 / 1_000_000.0

    HEADER = <<~MARKDOWN
      | Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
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

    # The baseline first, and then the variants in the order of their names.
    def rows
      measurements = @rounds.flatten
      configurations = measurements.map(&:configuration).uniq
      variants = measurements.map(&:variant).uniq.sort_by { |variant| variant == Variants::BASELINE ? '' : variant }

      configurations.product(variants).map { |configuration, variant| row(configuration, variant) }
    end

    def row(configuration, variant)
      speeds = @rounds.flatten.select { it.configuration == configuration && it.variant == variant }.flat_map(&:speeds)
      speed = BenchmarkTools::Statistics.median(speeds)
      numbers = [
        format('%.2f', speed),
        format('%.0f%%', speed / REAL_SPEED * BenchmarkTools::Statistics::PERCENT),
        format('%.1f%%', BenchmarkTools::Statistics.spread(speeds))
      ]

      "| #{[configuration, variant, *numbers, *comparison(configuration, variant)].join(' | ')} |\n"
    end

    def comparison(configuration, variant)
      return ['', ''] if variant == Variants::BASELINE

      changes = @rounds.map { |round| change_in(round, configuration, variant) }

      [signed(BenchmarkTools::Statistics.median(changes)), changes.map { |change| signed(change) }.join(', ')]
    end

    # How much faster than the baseline of the same round the variant was.
    def change_in(round, configuration, variant)
      speeds = round.select { it.configuration == configuration }.to_h { [it.variant, it.speed] }

      ((speeds.fetch(variant) / speeds.fetch(Variants::BASELINE)) - 1) * BenchmarkTools::Statistics::PERCENT
    end

    def signed(percentage) = format('%+.1f%%', percentage)
  end
end
