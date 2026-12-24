# frozen_string_literal: true

require_relative '../spec/support/test_roms'

namespace :test_roms do
  desc 'Run every test ROM about the timing and the picture, and write how many pass in docs/test-roms.md'
  task :report do
    report = TestRoms::Report.new

    puts report.to_markdown
    report.write_into('docs/test-roms.md')
  end
end
