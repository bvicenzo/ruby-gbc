# frozen_string_literal: true

require 'net/http'
require 'openssl'
require 'uri'
require 'zlib'

module TestRoms
  # A source could not deliver a file: unreachable, too slow, or it answered with something other than the file.
  class DownloadError < StandardError; end

  # Downloads one file over HTTP, following redirects, because GitHub serves the files of a release from another
  # address. Every failure is a DownloadError, so the caller can move on to the next source.
  class Downloader
    MAXIMUM_REDIRECTS = 5
    TIMEOUTS = { open_timeout: 10, read_timeout: 60 }.freeze
    # By default Net::HTTP hands over a file that was cut short as if it were whole.
    CONNECTION_OPTIONS = { **TIMEOUTS, ignore_eof: false }.freeze
    TRANSFER_FAILURES = [
      SocketError,
      SystemCallError,
      IOError,
      Timeout::Error,
      OpenSSL::SSL::SSLError,
      Net::ProtocolError,
      Net::HTTPBadResponse,
      Net::HTTPHeaderSyntaxError,
      URI::Error,
      Zlib::Error
    ].freeze

    def get(url)
      location = URI(url)

      (MAXIMUM_REDIRECTS + 1).times do
        response = request(location)
        return response.body if response.is_a?(Net::HTTPOK)

        location = URI.join(location, redirect_target(response))
      end

      raise DownloadError, "more than #{MAXIMUM_REDIRECTS} redirects"
    rescue *TRANSFER_FAILURES => error
      raise DownloadError, error.message
    end

    private

    def request(location)
      use_ssl = location.is_a?(URI::HTTPS)

      Net::HTTP.start(location.host, location.port, use_ssl:, **CONNECTION_OPTIONS) do |connection|
        connection.get(location.request_uri)
      end
    end

    def redirect_target(response)
      target = response['location'] if response.is_a?(Net::HTTPRedirection)

      target or raise DownloadError, "answered #{response.code}"
    end
  end
end
