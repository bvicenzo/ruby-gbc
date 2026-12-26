# frozen_string_literal: true

require 'fileutils'
require 'socket'
require 'tmpdir'

# The socket of Hyprland, where it would be: it takes a request, answers it and closes the connection. `answer` is the
# text for every request, or a Hash with that of each. With nil it says nothing, as a Hyprland that has stopped.
class FakeHyprland
  INSTANCE = 'a_session'
  REQUEST_SIZE = 4096

  # What it was asked for until now.
  attr_reader :requests

  def initialize(answer:)
    @folder = Dir.mktmpdir
    FileUtils.mkdir_p(File.dirname(socket_path))
    @server = UNIXServer.new(socket_path)
    @requests = []
    @connections = []
    @thread = Thread.new { loop { serve(answer) } }
  end

  def environment = { 'HYPRLAND_INSTANCE_SIGNATURE' => INSTANCE, 'XDG_RUNTIME_DIR' => @folder }

  def socket_path = File.join(@folder, 'hypr', INSTANCE, '.socket.sock')

  def close
    @thread.kill
    [*@connections, @server].each(&:close)
    FileUtils.remove_entry(@folder)
  end

  private

  def serve(answer)
    connection = @server.accept
    @connections << connection
    request = connection.readpartial(REQUEST_SIZE)
    @requests << request
    return unless answer

    connection.write(answer.is_a?(Hash) ? answer.fetch(request) : answer)
    connection.close
  end
end
