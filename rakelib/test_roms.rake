# frozen_string_literal: true

require_relative '../spec/support/test_roms'

namespace :test_roms do
  desc 'Fetch the test ROMs, CPU cases and logs that are missing or damaged; a group (roms, cpu_cases, cpu_logs) alone'
  task :fetch, [:group] do |_task, arguments|
    packages = TestRoms.manifest.packages_in(arguments[:group])
    fetcher = TestRoms::Fetcher.new(packages:, directory: TestRoms::DIRECTORY, sources: TestRoms::Sources.new)

    fetcher.fetch { |name, outcome| puts "#{outcome.to_s.tr('_', ' ')}: #{name}" }
  rescue TestRoms::UnknownGroupError, TestRoms::FetchError => error
    abort error.message
  end
end
