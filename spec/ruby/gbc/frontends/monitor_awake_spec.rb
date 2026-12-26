# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/monitor_awake'
require 'stringio'

RSpec.describe Ruby::Gbc::Frontends::MonitorAwake do
  describe '.for' do
    let(:messages) { StringIO.new }

    # Such as macOS, or a Linux with no desktop that we know.
    context 'when the system has no way that we know' do
      it 'does nothing, says nothing, and lets the game go on', :aggregate_failures do
        monitor_awake = described_class.for(environment: {}, messages:)

        expect { [true, true, false].each { |now| monitor_awake.playing(now) } }.not_to raise_error
        expect(messages.string).to be_empty
      end
    end

    context 'when the desktop is Hyprland' do
      let(:hyprland) { FakeHyprland.new(answer: 'ok') }

      after { hyprland.close }

      it 'asks it' do
        described_class.for(environment: hyprland.environment, messages:).playing(true)

        expect(hyprland.requests.size).to eq(1)
      end
    end

    # As on Omarchy 4.6.3.
    context 'when the desktop is Hyprland, and the session has the service of the others', :session_bus do
      let(:hyprland) { FakeHyprland.new(answer: 'ok') }
      let(:bus) { PrivateSessionBus.new }

      after { [hyprland, bus].each(&:close) }

      it 'asks only that service', :aggregate_failures do
        service = bus.serve(FakeScreenSaver.new)
        described_class.for(environment: { **hyprland.environment, **bus.environment }, messages:).playing(true)

        expect(service.calls.size).to eq(1)
        expect(hyprland.requests).to be_empty
      end
    end

    context 'when the desktop has the service of the others', :session_bus do
      let(:bus) { PrivateSessionBus.new }

      after { bus.close }

      it 'asks that' do
        service = bus.serve(FakeScreenSaver.new)
        described_class.for(environment: bus.environment, messages:).playing(true)

        expect(service.calls.size).to eq(1)
      end
    end
  end

  describe '#playing' do
    subject(:monitor_awake) { described_class.new(way, messages:) }

    let(:messages) { StringIO.new }
    let(:way) { class_double(described_class::NoWay, start: nil, go_on: nil, stop: nil) }

    context 'when nobody has played yet' do
      it 'asks nothing', :aggregate_failures do
        monitor_awake.playing(false)

        expect(way).not_to have_received(:start)
        expect(way).not_to have_received(:stop)
      end
    end

    context 'when somebody plays, stops, and plays again' do
      it 'starts twice, goes on in the other frames, and stops once', :aggregate_failures do
        [true, true, true, false, false, true].each { |now| monitor_awake.playing(now) }

        expect(way).to have_received(:start).twice
        expect(way).to have_received(:go_on).twice
        expect(way).to have_received(:stop).once
      end
    end

    context 'when the way does not work' do
      before { allow(way).to receive(:start).and_raise(described_class::Unavailable, 'no answer') }

      it 'says so once, does not ask again, and lets the game go on', :aggregate_failures do
        expect { [true, true, false, true].each { |now| monitor_awake.playing(now) } }.not_to raise_error
        expect(messages.string).to eq("the monitor may turn off while you play: no answer\n")
        expect(way).to have_received(:start).once
      end
    end

    context 'when the way stops working in the middle of a game' do
      before { allow(way).to receive(:go_on).and_raise(described_class::Unavailable, 'no answer') }

      it 'says so once, does not ask again, and lets the game go on', :aggregate_failures do
        expect { [true, true, true, false].each { |now| monitor_awake.playing(now) } }.not_to raise_error
        expect(messages.string).to eq("the monitor may turn off while you play: no answer\n")
        expect(way).to have_received(:go_on).once
        expect(way).not_to have_received(:stop)
      end
    end
  end
end
