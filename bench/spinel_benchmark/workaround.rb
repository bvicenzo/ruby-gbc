# frozen_string_literal: true

require 'open3'
require 'rbconfig'
require 'tmpdir'

module SpinelBenchmark
  # A change that the emulator's code needs before Spinel compiles it, and that `lib/` does not have, because the defect
  # is of Spinel and may be gone in its next release. It has two files in `spinel/workarounds/`: a small program that
  # shows the defect, and the patch.
  class Workaround
    DIRECTORY = File.join(BenchmarkTools::REPOSITORY, 'spinel/workarounds')

    def self.all(directory: DIRECTORY)
      Dir[File.join(directory, '*.patch')].map { |patch| new(File.basename(patch, '.patch'), directory:) }
    end

    attr_reader :name

    def initialize(name, directory: DIRECTORY)
      @name = name
      @program = File.join(directory, "#{name}.rb")
      @patch = File.join(directory, "#{name}.patch")
    end

    # Whether the small program, compiled, still does something else than in Ruby.
    def needed?(compiler) = output_with(compiler) != output_of(RbConfig.ruby, @program)

    # Changes the copy of the code that is in a folder.
    def apply(root)
      output, status = Open3.capture2e('patch', '--strip=1', '--batch', '--directory', root, '--input', @patch)
      return if status.success?

      raise BenchmarkTools::Error, "the workaround #{@name} does not fit the code any more:\n#{output}"
    end

    private

    def output_with(compiler)
      Dir.mktmpdir do |directory|
        executable = File.join(directory, @name)
        _words_of_spinel, status = Open3.capture2e(compiler, @program, '-o', executable)

        output_of(executable) if status.success?
      end
    end

    def output_of(*command) = Open3.capture2e(*command).first
  end
end
