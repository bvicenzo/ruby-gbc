# frozen_string_literal: true

require 'timeout'

module Ruby
  module Gbc
    module Frontends
      class MonitorAwake
        # The way of GNOME, KDE and most of the other desktops of Linux: a service with the name of
        # `org.freedesktop.ScreenSaver`, on the bus through which the programs of a session talk, D-Bus
        # (https://specifications.freedesktop.org/idle-inhibit-spec/latest/). It gives a number to who asks it to keep
        # the monitor on, and takes it back at the end. If the program dies, the bus tells it.
        class ScreenSaver
          # The name of the variable that says where the bus is: one or more addresses.
          BUS = 'DBUS_SESSION_BUS_ADDRESS'
          SEPARATOR = ';'
          # The gem does not fail well with the other kinds of address: with `tcp:` it ends the program
          # (https://github.com/mvidner/ruby-dbus/blob/v0.25.0/lib/dbus/message_queue.rb, `connect_to_tcp`).
          KIND = 'unix:'

          NAME = 'org.freedesktop.ScreenSaver'
          PATH = '/org/freedesktop/ScreenSaver'
          PROGRAM = 'ruby-gbc'
          REASON = 'Playing a game'

          # In seconds. The gem would wait with no end.
          LONGEST_ANSWER = 1

          # Nil when the session has no such service, or there is no gem to talk to it.
          def self.find(environment, longest_answer: LONGEST_ANSWER)
            address = environment[BUS].to_s.split(SEPARATOR).find { |candidate| candidate.start_with?(KIND) }
            return unless address && gem?

            way = new(address, longest_answer:)
            way if way.there?
          end

          def self.gem?
            require 'dbus'
            true
          rescue LoadError
            false
          end
          private_class_method :gem?

          # Some of those of the gem are not StandardError.
          def self.failures
            [
              StandardError,
              DBus::TypeException,
              DBus::IncompleteBufferException,
              DBus::InvalidMethodName,
              DBus::InvalidIntrospectionData,
              DBus::InvalidPacketException,
              DBus::Type::SignatureException
            ]
          end

          def initialize(address, longest_answer: LONGEST_ANSWER)
            @address = address
            @longest_answer = longest_answer
          end

          # Whether some program of the session has the service now.
          def there?
            ask { bus.proxy.NameHasOwner(NAME).first }
          rescue Unavailable
            false
          end

          def start
            @number = ask { service.Inhibit(PROGRAM, REASON).first }
          end

          def go_on = nil

          # If the service does not take the number back, to leave the bus does the same.
          def stop
            ask { service.UnInhibit(@number) }
          rescue Unavailable
            nil
          end

          private

          # After a failure it leaves the bus: an answer that comes too late would keep the monitor on until the program
          # ended. The next time it connects again.
          def ask(&)
            Timeout.timeout(@longest_answer, &)
          rescue *self.class.failures => error
            leave
            raise Unavailable, "the desktop refused it, with #{error.name}" if error.is_a?(DBus::Error)

            raise Unavailable, 'the desktop does not answer'
          end

          def leave
            @bus.message_queue.socket.close if @bus
            @bus = nil
          end

          def bus = @bus ||= DBus::RemoteBus.new(@address)

          def service = bus.service(NAME).object(PATH)[NAME]
        end
      end
    end
  end
end
