# frozen_string_literal: true

require 'fileutils'

module SpinelBenchmark
  # A copy of the code for Spinel to compile, with the workarounds that it still needs. The repository stays as it is.
  class SourceCopy
    FOLDERS = %w[lib bench spinel spec/support].freeze
    # What the programs open while they run, by a path that starts from their own code.
    LINKED_FOLDERS = %w[roms spec/fixtures].freeze

    def initialize(
      directory: File.join(Release::DIRECTORY, 'source'),
      repository: BenchmarkTools::REPOSITORY,
      workarounds: Workaround.all
    )
      @directory = directory
      @repository = repository
      @workarounds = workarounds
    end

    # Copies the code as it is now, and gives the path of one of its programs in the copy.
    def path_of(program, compiler:)
      copy_code
      needed_workarounds(compiler).each { |workaround| workaround.apply(@directory) }

      program.sub(@repository, @directory)
    end

    private

    def copy_code
      FileUtils.rm_rf(@directory)
      FOLDERS.each do |folder|
        FileUtils.mkdir_p(File.dirname(File.join(@directory, folder)))
        FileUtils.cp_r(File.join(@repository, folder), File.join(@directory, folder))
      end
      LINKED_FOLDERS.each { |folder| FileUtils.ln_s(File.join(@repository, folder), File.join(@directory, folder)) }
    end

    # Asks once, because to compile the small programs takes some seconds, and says which ones can be deleted.
    def needed_workarounds(compiler)
      @needed_workarounds ||= @workarounds.select do |workaround|
        needed = workaround.needed?(compiler)
        warn "Spinel does not need the workaround #{workaround.name} any more: it can be deleted" unless needed

        needed
      end
    end
  end
end
