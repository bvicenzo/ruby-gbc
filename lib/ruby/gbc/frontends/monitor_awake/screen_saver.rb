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
          # The gem does not fail well with the other kinds of address: with one of them it ends the program.
          KIND = 'unix:'

          NAME = 'org.freedesktop.ScreenSaver'
          PATH = '/org/freedesktop/ScreenSaver'
          PROGRAM = 'ruby-gbc'
          REASON = 'Playing a game'

          # In seconds. The gem would wait with no end, and that of GNOME may never answer
          # (https://bugzilla.gnome.org/show_bug.cgi?id=721054).
          LONGEST_ANSWER = 1

          # Nil when the session has no such service, or there is no gem to talk to it.
          def self.find(environment, longest_answer: LONGEST_ANSWER)
            address = environment[BUS].to_s.split(SEPARATOR).find { |one| one.start_with?(KIND) }
            return unless address && gem?

            Timeout.timeout(longest_answer) do
              bus = DBus::RemoteBus.new(address)
              new(bus, longest_answer:) if bus.proxy.NameHasOwner(NAME).first
            end
          rescue *failures
            nil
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

          # `bus` is a connection of the gem ruby-dbus.
          def initialize(bus, longest_answer: LONGEST_ANSWER)
            @bus = bus
            @longest_answer = longest_answer
          end

          def start
            @number = ask { |service| service.Inhibit(PROGRAM, REASON).first }
          end

          def go_on = nil

          def stop
            ask { |service| service.UnInhibit(@number) }
          end

          private

          def ask
            Timeout.timeout(@longest_answer) { yield service }
          rescue *self.class.failures => error
            raise Unavailable, "the desktop does not answer: #{error.message}"
          end

          def service = @service ||= @bus.service(NAME).object(PATH)[NAME]
        end
      end
    end
  end
end
