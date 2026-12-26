# frozen_string_literal: true

require 'dbus'

# A D-Bus of the specs' own, so that they ask nothing of the desktop: the daemon `dbus-daemon`, and what is served on
# it. Examples tagged `:session_bus` are pending in a computer without the daemon.
class PrivateSessionBus
  DAEMON = 'dbus-daemon'

  def self.available?
    ENV.fetch('PATH', '').split(File::PATH_SEPARATOR).any? { |folder| File.executable?(File.join(folder, DAEMON)) }
  end

  attr_reader :address

  def initialize
    @daemon = IO.popen([DAEMON, '--session', '--nofork', '--print-address=1'])
    @address = @daemon.gets.strip
    @loop = DBus::Main.new
  end

  def environment = { 'DBUS_SESSION_BUS_ADDRESS' => address }

  # Gives the service back.
  def serve(service)
    bus = DBus::RemoteBus.new(address)
    bus.object_server.export(service)
    bus.request_name(service.class::NAME)
    @loop << bus
    @thread = Thread.new { @loop.run }
    # When the bus goes away first, this thread finds a broken pipe.
    @thread.report_on_exception = false
    service
  end

  # How many programs are connected to it, but for the one that asks. The bus takes a moment to notice that one left.
  def clients
    sleep 0.05
    asking = DBus::RemoteBus.new(address)
    names = asking.proxy.ListNames.first
    asking.message_queue.socket.close

    names.count { |name| name.start_with?(':') } - 1
  end

  # As when the session ends. Doing it again does nothing.
  def close
    return if @daemon.closed?

    @thread&.kill
    Process.kill('TERM', @daemon.pid)
    @daemon.close
  end
end

# The service that keeps the monitor on (https://specifications.freedesktop.org/idle-inhibit-spec/latest/). It answers
# the methods in `refusing` with an error, and never answers those in `silent`.
class FakeScreenSaver < DBus::Object
  NAME = 'org.freedesktop.ScreenSaver'
  PATH = '/org/freedesktop/ScreenSaver'
  NUMBER = 7
  ERROR = 'org.freedesktop.DBus.Error.Failed'

  # What it was asked for until now.
  attr_reader :calls

  def initialize(refusing: [], silent: [])
    super(PATH)
    @refusing = refusing
    @silent = silent
    @calls = []
  end

  dbus_interface NAME do
    dbus_method :Inhibit, 'in application_name:s, in reason_for_inhibit:s, out cookie:u' do |program, reason|
      take(:Inhibit, program, reason)
      [NUMBER]
    end
    dbus_method :UnInhibit, 'in cookie:u' do |number|
      take(:UnInhibit, number)
      []
    end
  end

  private

  def take(method, *arguments)
    @calls << [method, *arguments]
    sleep if @silent.include?(method)
    raise DBus.error(ERROR), 'refused' if @refusing.include?(method)
  end
end
