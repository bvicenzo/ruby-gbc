# frozen_string_literal: true

require 'open3'

module BenchmarkTools
  # The conditions of a benchmark, without which its numbers cannot be compared with others.
  class Machine
    UNKNOWN = 'unknown'

    def self.current
      new(
        processors: read('/proc/cpuinfo'),
        load_average: read('/proc/loadavg'),
        power_profile: answer_of('powerprofilesctl', 'get')
      )
    end

    def self.read(path) = File.exist?(path) ? File.read(path) : ''
    private_class_method :read

    def self.answer_of(*command)
      Open3.capture2(*command).first
    rescue Errno::ENOENT
      ''
    end
    private_class_method :answer_of

    # Each is what the system says, or an empty text where it says nothing.
    def initialize(processors:, load_average:, power_profile:)
      @processors = processors
      @load_average = load_average
      @power_profile = power_profile
    end

    def description
      processor = @processors[/^model name\s*: (.*)$/, 1] || "processor #{UNKNOWN}"
      power_profile = @power_profile[/\S+/] || UNKNOWN
      load = @load_average[/\S+/] || UNKNOWN

      "#{RUBY_DESCRIPTION}; #{processor}; power profile #{power_profile}; load #{load} at the start"
    end
  end
end
