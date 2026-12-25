# frozen_string_literal: true

# https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, nrx2_glitch, and SameSuite's `channel_1_nrx2_glitch`.
RSpec.describe Ruby::Gbc::Cgb::Sound::Envelope do
  describe '#rewrite' do
    subject(:envelope) { described_class.new }

    # On the DMG it adds 1.
    context 'when the pace was 0 and it goes down' do
      before do
        envelope.write(0x50)
        envelope.trigger(before_tick: false)
      end

      it('leaves the volume') { expect { envelope.rewrite(0x50) }.not_to change(envelope, :volume).from(5) }

      it 'moves the volume with a pace' do
        expect { envelope.rewrite(0x51) }.to change(envelope, :volume).from(5).to(4)
      end
    end

    context 'when it goes from up to down' do
      before do
        envelope.write(0x58)
        envelope.trigger(before_tick: false)
      end

      it 'takes the volume from 16' do
        expect { envelope.rewrite(0x50) }.to change(envelope, :volume).from(5).to(11)
      end

      it 'takes the volume from 16, and moves it, with a pace' do
        expect { envelope.rewrite(0x51) }.to change(envelope, :volume).from(5).to(10)
      end
    end

    context 'when it goes from down to up' do
      context 'and the pace was 0' do
        before do
          envelope.write(0x50)
          envelope.trigger(before_tick: false)
        end

        it 'takes the volume from 15' do
          expect { envelope.rewrite(0x59) }.to change(envelope, :volume).from(5).to(10)
        end
      end

      context 'and the pace was not 0' do
        before do
          envelope.write(0x51)
          envelope.trigger(before_tick: false)
        end

        it 'takes the volume from 14' do
          expect { envelope.rewrite(0x59) }.to change(envelope, :volume).from(5).to(9)
        end
      end
    end
  end
end
