# frozen_string_literal: true

require 'fileutils'
require 'open3'

module SpinelBenchmark
  # Makes an executable of a program for each configuration, and keeps it until a file that it may come from changes.
  class Compiler
    FETCH_COMMAND = 'bundle exec rake spinel:fetch'
    SOURCES = File.join(BenchmarkTools::REPOSITORY, '{lib,bench,spinel,spec/support}/**/*.{rb,rbs,patch}')
    # The options of the command line (https://github.com/matz/spinel/blob/2026.12.22.1/docs/rbs-extract.md). Spinel
    # trusts the type seeds, and only a program made with the last configuration checks them while it runs.
    TYPE_SEEDS = ['--rbs', File.join(BenchmarkTools::REPOSITORY, 'spinel/sig')].freeze
    OPTIONS = {
      'spinel' => [],
      'spinel with types' => TYPE_SEEDS,
      'spinel with types and wrapping integers' => [*TYPE_SEEDS, '--int-overflow=wrap'],
      'spinel with checked types' => [*TYPE_SEEDS, '--cc=cc -DSP_RBS_CHECK']
    }.freeze
    COMPARED = OPTIONS.keys.first(3).freeze
    # Spinel ends with why it refused a program, after any number of warnings.
    LAST_WORDS = 5

    def initialize(release: Release.new, directory: Release::DIRECTORY, sources: Dir[SOURCES], copy: SourceCopy.new)
      @release = release
      @directory = directory
      @sources = sources
      @copy = copy
    end

    # The path of the executable of a program, which is compiled if there is none, or only an old one.
    def executable(program, configuration)
      options = options_of(configuration)
      raise BenchmarkTools::Error, "Spinel is not here: run #{FETCH_COMMAND}" unless @release.built?

      path = File.join(@directory, "#{File.basename(program, '.rb')}-#{configuration.tr(' ', '-')}")
      compile(program, options, path) unless up_to_date?(path)

      path
    end

    private

    def options_of(configuration)
      OPTIONS.fetch(configuration) do
        unknown_name_message = "there is no configuration #{configuration.inspect}; " \
                               "there are #{OPTIONS.keys.join(', ')}"
        raise BenchmarkTools::UnknownConfiguration, unknown_name_message
      end
    end

    def up_to_date?(path) = File.file?(path) && @sources.none? { |source| File.mtime(source) > File.mtime(path) }

    # The old one goes away first, so that nobody measures it when Spinel refuses the program. The new one is as old as
    # the start of the compilation, which takes minutes, so a file that is saved meanwhile counts as newer.
    def compile(program, options, path)
      FileUtils.rm_f(path)
      started_at = Time.now
      compiler = @release.compiler
      output, status = Open3.capture2e(compiler, @copy.path_of(program, compiler:), *options, '-o', path)
      return File.utime(started_at, started_at, path) if status.success?

      last_words = output.lines.last(LAST_WORDS).join
      raise BenchmarkTools::FailedRun, "Spinel did not compile #{File.basename(program)}:\n#{last_words}"
    end
  end
end
