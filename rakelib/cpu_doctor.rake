# frozen_string_literal: true

require_relative '../lib/ruby/gbc'
require_relative '../spec/support/test_roms'

namespace :cpu do
  desc 'Compare the CPU with a whole reference log of Gameboy Doctor, from 1 to 11'
  task :doctor, [:number] do |_task, arguments|
    result = TestRoms::LogComparison.of(arguments[:number].to_i).result
    puts "#{result.lines} lines match"
    abort "The next one does not.\nThe log: #{result.expected}\nOurs:    #{result.actual}" unless result.match?

    puts 'All lines match'
  rescue ArgumentError => error
    abort error.message
  rescue Errno::ENOENT
    abort 'The logs and their ROMs are not here: run bundle exec rake test_roms:fetch'
  end
end
