# frozen_string_literal: true

module TestRoms
  # No source delivered what the manifest expects.
  class FetchError < StandardError; end

  # Tries the sources of a file in order. Everything is verified by checksum, so any source that delivers the expected
  # content is as good as the original one.
  class Sources
    def initialize(downloader: Downloader.new)
      @downloader = downloader
    end

    # Hands the content of each source to the block until it accepts one, and returns what the block returned. The block
    # refuses a content by raising an InvalidContentError. `name` says what was asked for when every source fails.
    def deliver(name, urls)
      failures = urls.map do |url|
        return yield(@downloader.get(url))
      rescue DownloadError, InvalidContentError => error
        "#{url}: #{error.message}"
      end

      raise FetchError, "No source delivered #{name}:\n  #{failures.join("\n  ")}"
    end
  end
end
