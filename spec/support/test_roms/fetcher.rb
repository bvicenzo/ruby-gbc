# frozen_string_literal: true

require 'fileutils'

module TestRoms
  # Makes every package complete and intact in a directory. The first package that no source delivers stops the fetch.
  class Fetcher
    PARTIAL_FILE_SUFFIX = '.partial'

    def initialize(packages:, directory:, sources:)
      @packages = packages
      @directory = directory
      @sources = sources
    end

    # Yields the name of each package and its outcome, :up_to_date or :downloaded, as soon as it is settled.
    def fetch
      @packages.each do |package|
        outcome = fetch_package(package)
        yield package.name, outcome
      end
    end

    private

    def fetch_package(package)
      outcome = :up_to_date
      package.each_missing_file(@directory, @sources) do |path, content|
        write(File.join(@directory, path), content)
        outcome = :downloaded
      end

      outcome
    end

    # An interrupted write never leaves a damaged file under the final name.
    def write(file_path, content)
      partial_file_path = "#{file_path}#{PARTIAL_FILE_SUFFIX}"

      FileUtils.mkdir_p(File.dirname(file_path))
      File.binwrite(partial_file_path, content)
      File.rename(partial_file_path, file_path)
    ensure
      FileUtils.rm_f(partial_file_path)
    end
  end
end
