# frozen_string_literal: true

module CpuBenchmark
  # The name given is of no variant.
  class UnknownVariant < BenchmarkTools::Error; end

  # The same code written in other ways, only to compare their speeds. Each is a file of the folder `variants` that
  # reopens classes of the emulator, so it is loaded only in a process that does nothing else.
  module Variants
    # The code as it is.
    BASELINE = 'baseline'
    DIRECTORY = File.expand_path('variants', __dir__)

    def self.names = [BASELINE, *Dir.children(DIRECTORY).map { |file| File.basename(file, '.rb') }.sort]

    def self.path(name)
      path = File.join(DIRECTORY, "#{name}.rb")
      return path if File.exist?(path)

      raise UnknownVariant, "there is no variant #{name.inspect}; there are #{names.join(', ')}"
    end

    def self.load(name)
      require path(name) unless name == BASELINE
    end
  end
end
