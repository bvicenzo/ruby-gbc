# frozen_string_literal: true

require_relative '../bench/spinel_benchmark'

namespace :spinel do
  desc 'Fetch and build the version of Spinel that rake bench:spinel compiles with, in tmp/spinel'
  task :fetch do
    puts "Spinel #{SpinelBenchmark::Release::VERSION}: to build it takes some minutes, once"
    compiler = SpinelBenchmark::Release.new.build

    puts IO.popen([compiler, '--version'], &:read)
  rescue BenchmarkTools::Error => error
    abort error.message
  end
end
