# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_Registers.html#ff12--aud1env-channel-1-volume--envelope and
# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior.
RSpec.describe Ruby::Gbc::Apu::Envelope do
  describe '#converter_on?' do
    subject(:envelope) { described_class.new }

    context 'when the volume is 0 and it goes down' do
      before { envelope.write(0x07) }

      it { expect(envelope).not_to be_converter_on }
    end

    context 'when the volume is 0 and it goes up' do
      before { envelope.write(0x08) }

      it { expect(envelope).to be_converter_on }
    end

    context 'when the volume is 1 and it goes down' do
      before { envelope.write(0x10) }

      it { expect(envelope).to be_converter_on }
    end
  end

  describe '#trigger' do
    subject(:envelope) { described_class.new }

    before { envelope.write(0xA2) }

    it 'sets the initial volume' do
      expect { envelope.trigger(before_tick: false) }.to change(envelope, :volume).from(0).to(10)
    end

    it 'does not count the tick that comes next, when there is one', :aggregate_failures do
      envelope.trigger(before_tick: true)

      expect { 2.times { envelope.tick } }.not_to change(envelope, :volume)
      expect { envelope.tick }.to change(envelope, :volume).to(9)
    end
  end

  describe '#tick' do
    subject(:envelope) { described_class.new }

    context 'when the pace is 0' do
      before do
        envelope.write(0xA0)
        envelope.trigger(before_tick: false)
      end

      it('leaves the volume as it is') { expect { 20.times { envelope.tick } }.not_to change(envelope, :volume) }
    end

    context 'when the pace is 3' do
      before do
        envelope.write(0xA3)
        envelope.trigger(before_tick: false)
      end

      it 'changes the volume at every third tick', :aggregate_failures do
        expect { 2.times { envelope.tick } }.not_to change(envelope, :volume)
        expect { envelope.tick }.to change(envelope, :volume).from(10).to(9)
        expect { 3.times { envelope.tick } }.to change(envelope, :volume).from(9).to(8)
      end
    end

    context 'when the volume gets to 0' do
      before do
        envelope.write(0x11)
        envelope.trigger(before_tick: false)
      end

      it('stays there') { expect { 3.times { envelope.tick } }.to change(envelope, :volume).from(1).to(0) }
    end

    context 'when the volume gets to 15' do
      before do
        envelope.write(0xE9)
        envelope.trigger(before_tick: false)
      end

      it('stays there') { expect { 3.times { envelope.tick } }.to change(envelope, :volume).from(14).to(15) }
    end
  end

  describe '#rewrite' do
    subject(:envelope) { described_class.new }

    # What programs use to turn the volume up by hand, and the only case that is the same on every DMG.
    context 'when $08 is written over $x8' do
      before do
        envelope.write(0x58)
        envelope.trigger(before_tick: false)
      end

      it 'adds 1 to the volume' do
        expect { envelope.rewrite(0x08) }.to change(envelope, :volume).from(5).to(6)
      end
    end

    context 'when $08 is written over $F8' do
      before do
        envelope.write(0xF8)
        envelope.trigger(before_tick: false)
      end

      it('starts again from 0') { expect { envelope.rewrite(0x08) }.to change(envelope, :volume).from(15).to(0) }
    end

    context 'when the pace was 0' do
      context 'and the volume had gone all the way' do
        before do
          envelope.write(0xE9)
          envelope.trigger(before_tick: false)
          2.times { envelope.tick }
          envelope.write(0x08)
        end

        it('leaves the volume') { expect { envelope.rewrite(0x08) }.not_to change(envelope, :volume).from(15) }
      end
    end

    context 'when the pace was not 0' do
      context 'and it went up' do
        before do
          envelope.write(0x59)
          envelope.trigger(before_tick: false)
        end

        it('leaves the volume') { expect { envelope.rewrite(0x09) }.not_to change(envelope, :volume) }
      end

      context 'and it went down' do
        before do
          envelope.write(0x51)
          envelope.trigger(before_tick: false)
        end

        it('adds 2') { expect { envelope.rewrite(0x51) }.to change(envelope, :volume).from(5).to(7) }
      end
    end

    context 'when the direction changes' do
      before do
        envelope.write(0x59)
        envelope.trigger(before_tick: false)
      end

      it 'takes the volume from 16' do
        expect { envelope.rewrite(0x51) }.to change(envelope, :volume).from(5).to(11)
      end
    end
  end
end
