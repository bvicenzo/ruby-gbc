# frozen_string_literal: true

module CpuBenchmark
  # Loads a file of the emulator again with some of its code replaced, so that a variant only says what is different and
  # follows the rest of the code as it changes.
  module SourceRewrite
    DIRECTORY = File.expand_path('../../lib/ruby/gbc', __dir__)

    # `replacements` has what to look for, and what to put in each place where it is, in the terms of String#gsub.
    def self.load(file, replacements, directory: DIRECTORY)
      path = File.join(directory, file)
      source = replacements.reduce(File.read(path)) do |code, (pattern, replacement)|
        found = code.match?(Regexp.union(pattern))
        raise BrokenVariant, "#{file} does not have #{pattern.inspect} any more" unless found

        code.gsub(pattern, replacement)
      end

      without_warnings { TOPLEVEL_BINDING.eval(source, path) }
    end

    # The constants and methods of the file are there already, and Ruby would warn about each.
    def self.without_warnings
      verbosity = $VERBOSE
      $VERBOSE = nil
      yield
    ensure
      $VERBOSE = verbosity
    end
    private_class_method :without_warnings
  end
end
