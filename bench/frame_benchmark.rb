# frozen_string_literal: true

require_relative 'benchmark_tools'

# Measures how many frames a second the emulator can play when nothing holds it back, always with the same stretch of
# the same games (plans/19-frame-benchmark.md). It is a tool of this repository, which the emulator never loads.
module FrameBenchmark
  # The parts of the emulator that a run needs.
  EMULATOR = %w[
    gbc
    gbc/frontends/driver
    gbc/frontends/headless
    gbc/frontends/jit
  ].freeze

  # The name given is of no workload.
  class UnknownWorkload < BenchmarkTools::Error; end

  # The same code drew other pictures, or made other sounds, so its speeds do not compare.
  class OtherOutput < BenchmarkTools::Error; end

  # Loads the emulator of the repository, or of the copy of it, that is in a folder. The commits from before there was a
  # driver cannot play a game.
  def self.load_emulator(root)
    EMULATOR.each { |file| require File.join(root, 'lib/ruby', file) }
  rescue LoadError => error
    raise BenchmarkTools::Error, "this code cannot play a game: #{error.message}"
  end
end

require_relative 'frame_benchmark/revision'
require_relative 'frame_benchmark/workload'
require_relative 'frame_benchmark/timed_frontend'
require_relative 'frame_benchmark/measurement'
require_relative 'frame_benchmark/late_jit'
require_relative 'frame_benchmark/session'
require_relative 'frame_benchmark/measuring_process'
require_relative 'frame_benchmark/rounds'
require_relative 'frame_benchmark/report'
require_relative 'frame_benchmark/comparison_report'
require_relative 'frame_benchmark/profiled_frontend'
require_relative 'frame_benchmark/profile_sample'
require_relative 'frame_benchmark/profile'
require_relative 'frame_benchmark/profile_report'
