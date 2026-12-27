# frozen_string_literal: true

require 'open3'

module BenchmarkTools
  # What a process that measures says: it may print anything, and the measurement is the last line.
  module LastLine
    # `command` ends with the file that runs, which is what the error names if it fails.
    def self.of(command, arguments, environment: {})
      output, status = Open3.capture2(environment, *command, *arguments)
      return output.lines.last if status.success?

      raise FailedRun, "the benchmark failed: #{[File.basename(command.last), *arguments].join(' ')}"
    end
  end
end
