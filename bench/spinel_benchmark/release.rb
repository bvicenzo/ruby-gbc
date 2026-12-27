# frozen_string_literal: true

require 'digest'
require 'etc'
require 'fileutils'

module SpinelBenchmark
  # The version of Spinel that we measure with, fetched and built in a folder of this repository that git ignores.
  # Nothing is installed in the system.
  class Release
    VERSION = '2026.12.22.1'
    NAME = "spinel-#{VERSION}".freeze
    URL = "https://github.com/matz/spinel/releases/download/#{VERSION}/#{NAME}.tar.xz".freeze
    # What GitHub says of the archive: https://github.com/matz/spinel/releases/tag/2026.12.22.1
    SHA256 = '25275d5aa3a71d3e6bee31b15479a54b2de46ad42e839c0ff033ce3a70b4d8ac'
    DIRECTORY = File.join(BenchmarkTools::REPOSITORY, 'tmp/spinel')
    # An empty file, which is there only after a build that went to its end.
    BUILT_MARK = 'built'

    def initialize(directory: DIRECTORY, sha256: SHA256, downloader: TestRoms::Downloader.new)
      @directory = directory
      @sha256 = sha256
      @downloader = downloader
      @folder = File.join(directory, NAME)
      @log = File.join(directory, 'build.log')
    end

    def built? = File.file?(File.join(@folder, BUILT_MARK))

    def compiler = File.join(@folder, 'bin/spinel')

    # Gives the path of the compiler. The build takes minutes, and only the first call does it.
    def build
      unless built?
        unpack(download)
        make
      end

      compiler
    end

    private

    def download
      archive = @downloader.get(URL)
      return archive if Digest::SHA256.hexdigest(archive) == @sha256

      raise BenchmarkTools::Error, "the archive of Spinel is not the one that we know: its SHA-256 is not #{@sha256}"
    rescue TestRoms::DownloadError => error
      raise BenchmarkTools::Error, "Spinel did not arrive from #{URL}: #{error.message}"
    end

    # What a build that stopped halfway left goes away first.
    def unpack(archive)
      archive_path = File.join(@directory, "#{NAME}.tar.xz")
      FileUtils.rm_rf(@folder)
      FileUtils.mkdir_p(@directory)
      File.binwrite(archive_path, archive)
      run('tar', '--extract', '--file', archive_path, '--directory', @directory)
    ensure
      FileUtils.rm_f(archive_path)
    end

    # The build asks git for the commit of Spinel. With no ceiling, git would find the one of this repository.
    def make
      run(
        'make',
        '--directory',
        @folder,
        "--jobs=#{Etc.nprocessors}",
        environment: { 'GIT_CEILING_DIRECTORIES' => @directory }
      )
      FileUtils.touch(File.join(@folder, BUILT_MARK))
    end

    def run(program, *, environment: {})
      return if system(environment, program, *, %i[out err] => [@log, 'w'])

      raise BenchmarkTools::Error, "#{program} failed, and #{@log} says why"
    end
  end
end
