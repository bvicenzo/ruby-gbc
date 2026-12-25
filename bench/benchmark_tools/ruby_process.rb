# frozen_string_literal: true

require 'open3'
require 'rbconfig'

module BenchmarkTools
  # Runs a script of a benchmark in a new process, so that no code compiled or replaced for one measurement is there for
  # the next.
  class RubyProcess
    # Whoever calls us may have chosen a JIT for itself, or run under Bundler, which loads a file of this repository even
    # when the emulator that is measured is in another folder.
    NOTHING_INHERITED = {
      'RUBYOPT' => nil,
      'RUBY_YJIT_ENABLE' => nil,
      'RUBY_ZJIT_ENABLE' => nil,
      'BUNDLER_SETUP' => nil
    }.freeze

    def initialize(script)
      @script = script
    end

    # The last line that the script prints. It gets the name of the configuration, and then the others.
    def last_line(*arguments)
      ruby = [RbConfig.ruby, *Configuration.flags(arguments.first)]
      output, status = Open3.capture2(NOTHING_INHERITED, *ruby, @script, *arguments)
      return output.lines.last if status.success?

      raise FailedRun, "the benchmark failed: #{[File.basename(@script), *arguments].join(' ')}"
    end
  end
end
