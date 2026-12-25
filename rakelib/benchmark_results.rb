# frozen_string_literal: true

require_relative '../bench/cpu_benchmark'
require_relative '../bench/frame_benchmark'

# What the rake tasks that measure have in common: which configurations and workloads they were asked for, in lists with
# commas between the names, and what happens to a table.
module BenchmarkResults
  FILE = File.expand_path('../docs/benchmarks.md', __dir__)

  def self.configurations(default) = ENV.fetch('CONFIGURATIONS', default.join(',')).split(',')

  def self.workloads = FrameBenchmark::Workload.chosen(ENV.fetch('WORKLOADS', nil))

  # Prints the report that the block gives for a title and the conditions. If RECORD has a title for it, it also goes to
  # the end of docs/benchmarks.md. What goes wrong ends the task with one sentence.
  def self.record(title, note:, subject: nil)
    conditions = "#{BenchmarkTools::Machine.current.description}; #{note}"
    full_title = [ENV.fetch('RECORD', title), subject].compact.join(': ')
    section = "\n#{yield(title: full_title, conditions:).to_markdown}"

    puts section
    File.write(FILE, section, mode: 'a') if ENV.has_key?('RECORD')
  rescue BenchmarkTools::Error => error
    abort error.message
  end
end
