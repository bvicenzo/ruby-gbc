# frozen_string_literal: true

# What `bench/frames.rb` does, for Spinel to compile: measures one workload, and prints the measurement as JSON. The
# game is also played by CRuby, so that a spec can check it:
#
#   ruby spinel/frames.rb yjit fairylake now
#
# `rake bench:spinel` compiles and runs it. It names each file that it needs, because Spinel has to know them all when it
# compiles (docs/spinel.md).
require_relative '../lib/ruby/gbc'
require_relative '../lib/ruby/gbc/frontends/driver'
require_relative '../lib/ruby/gbc/frontends/headless'
require_relative '../lib/ruby/gbc/frontends/jit'
require_relative '../bench/benchmark_tools'
require_relative '../bench/frame_benchmark/workload'
require_relative '../bench/frame_benchmark/timed_frontend'
require_relative '../bench/frame_benchmark/measurement'
require_relative '../bench/frame_benchmark/late_jit'
require_relative '../bench/frame_benchmark/session'

configuration, workload_name, revision = ARGV

begin
  workload = FrameBenchmark::Workload.chosen(workload_name).first
  puts FrameBenchmark::Session.new(workload).measure(configuration, revision:).to_json
rescue BenchmarkTools::Error => error
  abort error.message
end
