# frozen_string_literal: true

# Measures one workload with one configuration, and prints the measurement as JSON:
#
#   ruby bench/frames.rb yjit fairylake now .
#
# The last two are the name of the code measured, and the folder where it is. `rake bench:frames` and
# `rake bench:compare` run it for every workload and configuration, and make a table.
require_relative 'frame_benchmark'

configuration, workload_name, revision, root = ARGV

begin
  FrameBenchmark.load_emulator(File.expand_path(root))
  workload = FrameBenchmark::Workload.chosen(workload_name).first
  puts FrameBenchmark::Session.new(workload).measure(configuration, revision:).to_json
rescue BenchmarkTools::Error => error
  abort error.message
end
