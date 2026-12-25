# frozen_string_literal: true

module BenchmarkTools
  # What a table says about several values.
  module Statistics
    PERCENT = 100.0

    # The value in the middle, which one unusual run does not move as it would move the mean.
    def self.median(values)
      sorted = values.sort
      middle = sorted.size / 2
      return sorted[middle] if sorted.size.odd?

      (sorted[middle - 1] + sorted[middle]) / 2.0
    end

    # The value that this percentage of all of them does not pass.
    def self.percentile(values, percentage) = values.sort[(values.size * percentage / PERCENT).ceil - 1]

    # How far from the median the farthest value is, as a percentage of the median.
    def self.spread(values)
      median = median(values)

      values.map { |value| (value - median).abs }.max / median * PERCENT
    end
  end
end
