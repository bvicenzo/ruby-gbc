# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/monitor_awake'

RSpec.describe Ruby::Gbc::Frontends::MonitorAwake::Hyprland do
  describe '.find' do
    context 'when the desktop is another one' do
      it { expect(described_class.find({ 'XDG_RUNTIME_DIR' => '/run/user/1000' })).to be_nil }
    end

    context 'when the variable is empty' do
      let(:environment) { { 'HYPRLAND_INSTANCE_SIGNATURE' => '', 'XDG_RUNTIME_DIR' => '/run/user/1000' } }

      it { expect(described_class.find(environment)).to be_nil }
    end

    context 'when the variable is of a session that ended' do
      let(:environment) { { 'HYPRLAND_INSTANCE_SIGNATURE' => 'old', 'XDG_RUNTIME_DIR' => '/nonexistent' } }

      it { expect(described_class.find(environment)).to be_nil }
    end

    context 'when it is running' do
      let(:hyprland) { FakeHyprland.new(answer: 'ok') }

      after { hyprland.close }

      it('is the way to ask it') { expect(described_class.find(hyprland.environment)).to be_a(described_class) }
    end
  end

  describe '#start' do
    subject(:way) { described_class.new(hyprland.socket_path, longest_answer: 0.05) }

    let(:unavailable) { Ruby::Gbc::Frontends::MonitorAwake::Unavailable }

    after { hyprland.close }

    context 'when it understands Lua' do
      let(:hyprland) { FakeHyprland.new(answer: 'ok') }

      it 'makes it count the time from the start again' do
        way.start

        expect(hyprland.requests).to eq(['dispatch hl.dsp.force_idle(0)'])
      end
    end

    context 'when it understands only the older command' do
      let(:hyprland) do
        answers = { 'dispatch hl.dsp.force_idle(0)' => 'Invalid dispatcher', 'dispatch forceidle 0' => 'ok' }
        FakeHyprland.new(answer: answers)
      end

      it 'uses that from then on' do
        2.times { way.start }

        expect(hyprland.requests)
          .to eq(['dispatch hl.dsp.force_idle(0)', 'dispatch forceidle 0', 'dispatch forceidle 0'])
      end
    end

    context 'when it understands neither' do
      let(:hyprland) { FakeHyprland.new(answer: 'Invalid dispatcher') }

      it { expect { way.start }.to raise_error(unavailable, 'Hyprland answered "Invalid dispatcher"') }
    end

    context 'when it does not answer' do
      let(:hyprland) { FakeHyprland.new(answer: nil) }

      it { expect { way.start }.to raise_error(unavailable, 'Hyprland does not answer') }
    end

    context 'when it closes the connection with no answer' do
      let(:hyprland) { FakeHyprland.new(answer: '') }

      it { expect { way.start }.to raise_error(unavailable, /\AHyprland does not answer: /) }
    end
  end

  describe '#go_on' do
    subject(:way) { described_class.new(hyprland.socket_path, clock:) }

    let(:hyprland) { FakeHyprland.new(answer: 'ok') }
    let(:clock) { class_double(Ruby::Gbc::Frontends::MonotonicClock) }

    after { hyprland.close }

    context 'when less than half a minute passed' do
      before { allow(clock).to receive(:call).and_return(0, 29.9) }

      it 'does not ask again' do
        way.start
        way.go_on

        expect(hyprland.requests.size).to eq(1)
      end
    end

    context 'when half a minute passed' do
      before { allow(clock).to receive(:call).and_return(0, 30, 30, 59) }

      it 'asks again, and then waits as long' do
        way.start
        2.times { way.go_on }

        expect(hyprland.requests.size).to eq(2)
      end
    end
  end

  describe '#stop' do
    subject(:way) { described_class.new(hyprland.socket_path) }

    let(:hyprland) { FakeHyprland.new(answer: 'ok') }

    after { hyprland.close }

    it 'has nothing to undo' do
      way.stop

      expect(hyprland.requests).to be_empty
    end
  end
end
