# frozen_string_literal: true

# Profiles one workload with one configuration, and prints where the processor was as a list in JSON:
#
#   ruby bench/profile.rb yjit fairylake
#
# `rake profile:frames` runs it, and makes the tables.
require 'json'
require 'vernier'
require_relative 'frame_benchmark'

# Half of the profiler's own default, for twice as many samples.
MICROSECONDS_BETWEEN_SAMPLES = 250

configuration, workload_name = ARGV

begin
  FrameBenchmark.load_emulator(FrameBenchmark::Revision::REPOSITORY)
  workload = FrameBenchmark::Workload.chosen(workload_name).first
  collector = Vernier::Collector.new(:wall, interval: MICROSECONDS_BETWEEN_SAMPLES)
  puts FrameBenchmark::Profile.new(workload, collector:).samples(configuration).to_json
rescue BenchmarkTools::Error => error
  abort error.message
end
