# frozen_string_literal: true

require 'ruby/gbc/frontends/frame_pacing'

RSpec.describe Ruby::Gbc::Frontends::FramePacing do
  # https://gbdev.io/pandocs/Specifications.html: "Vertical Sync: 59.73 Hz".
  describe 'PERIOD' do
    it { expect(1 / described_class::PERIOD).to be_within(0.005).of(59.73) }
  end

  describe '#wait' do
    subject(:pacing) { described_class.new(clock:, sleeper:) }

    let(:clock) { -> { times.shift } }
    let(:sleeper) { instance_double(Proc, call: nil) }
    let(:period) { described_class::PERIOD }

    context 'when the frame ends after its time' do
      context 'and it is late by less than a frame' do
        let(:times) { [0.0, period * 1.5, period * 1.75] }

        it 'does not sleep, and the next frame has less time', :aggregate_failures do
          pacing.wait
          expect(sleeper).not_to have_received(:call)

          pacing.wait
          expect(sleeper).to have_received(:call).with(be_within(1e-9).of(period * 0.25))
        end
      end

      context 'and it is late by a whole frame' do
        let(:times) { [0.0, period * 2, period * 2.25] }

        it 'does not hurry to make up for it: the next frame has all of its time', :aggregate_failures do
          pacing.wait
          expect(sleeper).not_to have_received(:call)

          pacing.wait
          expect(sleeper).to have_received(:call).with(be_within(1e-9).of(period * 0.75))
        end
      end
    end

    context 'when the frame ends before its time' do
      let(:times) { [0.0, period * 0.25, period * 1.125] }

      it 'sleeps for the rest, counted from the start and not from when the last sleep ended', :aggregate_failures do
        pacing.wait
        expect(sleeper).to have_received(:call).with(be_within(1e-9).of(period * 0.75))

        pacing.wait
        expect(sleeper).to have_received(:call).with(be_within(1e-9).of(period * 0.875))
      end
    end
  end
end
