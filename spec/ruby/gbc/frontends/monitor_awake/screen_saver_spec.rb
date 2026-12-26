# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/monitor_awake'

RSpec.describe Ruby::Gbc::Frontends::MonitorAwake::ScreenSaver do
  describe '.find' do
    context 'when the session has no bus' do
      it { expect(described_class.find({})).to be_nil }
    end

    context 'when the address is of a kind that the gem cannot be trusted with' do
      it { expect(described_class.find({ 'DBUS_SESSION_BUS_ADDRESS' => 'tcp:host=nowhere,port=1' })).to be_nil }
    end

    context 'when the address leads nowhere' do
      it { expect(described_class.find({ 'DBUS_SESSION_BUS_ADDRESS' => 'unix:path=/nonexistent/bus' })).to be_nil }
    end

    context 'when the gem is not there' do
      before { allow(described_class).to receive(:require).with('dbus').and_raise(LoadError) }

      it { expect(described_class.find({ 'DBUS_SESSION_BUS_ADDRESS' => 'unix:path=/nonexistent/bus' })).to be_nil }
    end

    context 'when the bus does not answer' do
      around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

      it 'gives up' do
        server = UNIXServer.new('bus')

        expect(described_class.find({ 'DBUS_SESSION_BUS_ADDRESS' => 'unix:path=bus' }, longest_answer: 0.05)).to be_nil
        server.close
      end
    end

    context 'when nobody has the service', :session_bus do
      let(:bus) { PrivateSessionBus.new }

      after { bus.close }

      it { expect(described_class.find(bus.environment)).to be_nil }
    end

    context 'when the service is there, on the second of two addresses', :session_bus do
      let(:bus) { PrivateSessionBus.new }

      before { bus.serve(FakeScreenSaver.new) }

      after { bus.close }

      it 'is the way to ask it' do
        environment = { 'DBUS_SESSION_BUS_ADDRESS' => "disabled:;#{bus.address}" }

        expect(described_class.find(environment)).to be_a(described_class)
      end
    end
  end

  describe '#start', :session_bus do
    subject(:way) { described_class.find(bus.environment, longest_answer: 0.5) }

    let(:bus) { PrivateSessionBus.new }
    let(:unavailable) { Ruby::Gbc::Frontends::MonitorAwake::Unavailable }

    after { bus.close }

    context 'when the service answers' do
      it 'says who asks, and why' do
        service = bus.serve(FakeScreenSaver.new)
        way.start

        expect(service.calls).to eq([[:Inhibit, 'ruby-gbc', 'Playing a game']])
      end
    end

    context 'when the service refuses' do
      before { bus.serve(FakeScreenSaver.new(refusing: %i[Inhibit])) }

      it 'says so, with the name of the error' do
        message = 'the desktop refused it, with org.freedesktop.DBus.Error.Failed'

        expect { way.start }.to raise_error(unavailable, message)
      end
    end

    context 'when the service does not answer' do
      before { bus.serve(FakeScreenSaver.new(silent: %i[Inhibit])) }

      it { expect { way.start }.to raise_error(unavailable, 'the desktop does not answer') }

      # A late answer would keep the monitor on, with nobody to take it back.
      it 'leaves the bus', :aggregate_failures do
        before = bus.clients
        expect { way.start }.to raise_error(unavailable)

        expect(bus.clients).to eq(before)
      end
    end

    context 'when the bus went away' do
      before do
        bus.serve(FakeScreenSaver.new)
        way
        bus.close
      end

      it { expect { way.start }.to raise_error(unavailable, 'the desktop does not answer') }
    end
  end

  describe '#go_on', :session_bus do
    subject(:way) { described_class.find(bus.environment) }

    let(:bus) { PrivateSessionBus.new }

    after { bus.close }

    it 'asks nothing more: the first time is enough' do
      service = bus.serve(FakeScreenSaver.new)
      way.go_on

      expect(service.calls).to be_empty
    end
  end

  describe '#stop', :session_bus do
    subject(:way) { described_class.find(bus.environment) }

    let(:bus) { PrivateSessionBus.new }

    after { bus.close }

    context 'when the service answers' do
      it 'gives the number back' do
        service = bus.serve(FakeScreenSaver.new)
        way.start
        way.stop

        expect(service.calls.last).to eq([:UnInhibit, 7])
      end
    end

    # As one that started again meanwhile, and does not know the number.
    context 'when the service refuses' do
      it 'leaves the bus, which does the same, and can start again', :aggregate_failures do
        service = bus.serve(FakeScreenSaver.new(refusing: %i[UnInhibit]))
        before = bus.clients
        way.start
        way.stop
        expect(bus.clients).to eq(before)
        way.start

        expect(service.calls.map(&:first)).to eq(%i[Inhibit UnInhibit Inhibit])
      end
    end
  end
end
