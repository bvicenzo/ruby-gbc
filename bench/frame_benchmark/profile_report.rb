# frozen_string_literal: true

module FrameBenchmark
  # A section of docs/benchmarks.md that says where the time goes: by component, and in the methods that take the most.
  class ProfileReport
    SHOWN_METHODS = 25

    COMPONENT_HEADER = "| Component | Share |\n|---|---:|\n"
    METHOD_HEADER = "| Method | Component | Share |\n|---|---|---:|\n"

    def initialize(samples, title:, conditions:)
      @samples = samples
      @title = title
      @conditions = conditions
    end

    def to_markdown
      "### #{@title}\n\n#{@conditions}\n\n#{COMPONENT_HEADER}#{component_rows}\n#{METHOD_HEADER}#{method_rows}"
    end

    private

    def component_rows
      weights = @samples.group_by(&:component).transform_values { |samples| samples.sum(&:weight) }

      weights.sort_by { |_component, weight| -weight }.map { |component, weight| row(component, share(weight)) }.join
    end

    def method_rows
      @samples
        .sort_by { |sample| -sample.weight }
        .first(SHOWN_METHODS)
        .map { |sample| row("`#{sample.code}`", sample.component, share(sample.weight)) }
        .join
    end

    def row(*cells) = "| #{cells.join(' | ')} |\n"

    def share(weight) = format('%.1f%%', weight * BenchmarkTools::Statistics::PERCENT / @samples.sum(&:weight))
  end
end
