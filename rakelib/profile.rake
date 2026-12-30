# frozen_string_literal: true

require_relative 'benchmark_results'

namespace :profile do
  desc 'Say where the time goes while games are played: WORKLOADS=a,b, or all of them; CONFIGURATIONS=zjit'
  task :frames do
    process = BenchmarkTools::RubyProcess.new(File.expand_path('../bench/profile.rb', __dir__))

    configurations = BenchmarkResults.configurations([BenchmarkTools::Configuration::TARGET])

    BenchmarkResults.workloads.product(configurations) do |workload, configuration|
      BenchmarkResults.record('Where the time goes', subject: workload.name, note: configuration) do |labels|
        samples = FrameBenchmark::ProfileSample.list_from_json(process.last_line(configuration, workload.name))

        FrameBenchmark::ProfileReport.new(samples, **labels)
      end
    end
  rescue BenchmarkTools::Error => error
    abort error.message
  end
end
