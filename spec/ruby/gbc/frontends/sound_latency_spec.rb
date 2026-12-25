# frozen_string_literal: true

require 'ruby/gbc/frontends/sound_latency'

RSpec.describe Ruby::Gbc::Frontends::SoundLatency do
  describe '.request' do
    context 'when the system is not Linux' do
      let(:environment) { {} }

      it 'changes nothing' do
        expect { described_class.request(environment:, system: 'darwin24') }.not_to change(environment, :to_h)
      end
    end

    context 'when the system is Linux' do
      context 'and the user chose a latency' do
        let(:environment) { { 'PULSE_LATENCY_MSEC' => '30' } }

        it 'keeps it' do
          expect { described_class.request(environment:, system: 'linux-gnu') }.not_to change(environment, :to_h)
        end
      end

      context 'and nobody chose one' do
        let(:environment) { {} }

        it 'asks for 15 thousandths of a second' do
          expect { described_class.request(environment:, system: 'linux-gnu') }
            .to change(environment, :to_h).to('PULSE_LATENCY_MSEC' => '15')
        end
      end
    end
  end
end
