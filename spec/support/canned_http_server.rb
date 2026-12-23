# frozen_string_literal: true

require 'socket'

# A tiny HTTP server on this machine that gives prepared answers, so that the specs of the downloads exercise a real
# connection without touching the network. Stop it at the end of the example.
class CannedHttpServer
  NOT_FOUND = "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"

  def initialize
    @answers = {}
    @socket = TCPServer.new('127.0.0.1', 0)
    @port = @socket.local_address.ip_port
    @thread = Thread.new { loop { answer(@socket.accept) } }
  end

  def url(path) = "http://127.0.0.1:#{@port}#{path}"

  # Answers a path with bytes that need not be valid HTTP.
  def answer_raw(path, bytes)
    @answers[path] = bytes
  end

  # An announced size larger than the content imitates a connection that closes halfway through the file.
  def answer_file(path, content, announced_size: content.bytesize)
    headers = "HTTP/1.1 200 OK\r\nContent-Length: #{announced_size}\r\nConnection: close\r\n\r\n"
    answer_raw(path, headers.b + content.b)
  end

  # Without a location, the redirect says nothing about where to go.
  def answer_redirect(path, location: nil)
    location_header = "Location: #{location}\r\n" if location
    answer_raw(path, "HTTP/1.1 302 Found\r\n#{location_header}Content-Length: 0\r\nConnection: close\r\n\r\n")
  end

  # Serves the content at the end of a chain of redirects that starts at `path`.
  def answer_file_after_redirects(path, content, redirects:)
    stops = [path] + Array.new(redirects) { |stop| "#{path}/#{stop}" }

    stops.each_cons(2) { |from, to| answer_redirect(from, location: url(to)) }
    answer_file(stops.last, content)
  end

  def stop
    @thread.kill.join
    @socket.close
  end

  private

  def answer(connection)
    path = connection.gets.to_s.split[1]
    # The headers of the request, up to the empty line, say nothing the answers depend on.
    nil until connection.gets.to_s.chomp.empty?
    connection.write(@answers.fetch(path, NOT_FOUND))
  ensure
    connection.close
  end
end
