# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_Registers.html#ff12--aud1env-channel-1-volume--envelope,
# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior and
# https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c. Blargg's `dmg_sound` and Gambatte's `sound` judge them.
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

    context 'when no tick is about to come' do
      before { envelope.write(0xA2) }

      it 'sets the initial volume' do
        expect { envelope.trigger(before_tick: false) }.to change(envelope, :volume).from(0).to(10)
      end
    end

    context 'when a tick is about to come' do
      before do
        envelope.write(0xA2)
        envelope.trigger(before_tick: true)
      end

      it 'does not count that one', :aggregate_failures do
        expect { 2.times { envelope.tap(&:count).tap(&:prepare).move } }.not_to change(envelope, :volume)
        expect { envelope.tap(&:count).tap(&:prepare).move }.to change(envelope, :volume).to(9)
      end
    end

    context 'when the volume of the note before was about to move' do
      before do
        envelope.write(0xA1)
        envelope.trigger(before_tick: false)
        envelope.tap(&:count).prepare
        envelope.trigger(before_tick: false)
      end

      it('forgets it') { expect { envelope.move }.not_to change(envelope, :volume).from(10) }
    end
  end

  describe '#move' do
    subject(:envelope) { described_class.new }

    context 'when no tick is left, but nothing prepared the move' do
      before do
        envelope.write(0xA1)
        envelope.trigger(before_tick: false)
        envelope.count
      end

      it('leaves the volume as it is') { expect { envelope.move }.not_to change(envelope, :volume).from(10) }
    end

    context 'when the pace is 0' do
      before do
        envelope.write(0xA0)
        envelope.trigger(before_tick: false)
      end

      it 'leaves the volume as it is' do
        expect { 20.times { envelope.tap(&:count).tap(&:prepare).move } }.not_to change(envelope, :volume).from(10)
      end
    end

    context 'when the pace is 3' do
      before do
        envelope.write(0xA3)
        envelope.trigger(before_tick: false)
      end

      it 'changes the volume at every third tick', :aggregate_failures do
        expect { 2.times { envelope.tap(&:count).tap(&:prepare).move } }.not_to change(envelope, :volume)
        expect { envelope.tap(&:count).tap(&:prepare).move }.to change(envelope, :volume).from(10).to(9)
        expect { 3.times { envelope.tap(&:count).tap(&:prepare).move } }
          .to change(envelope, :volume).from(9).to(8)
      end
    end

    context 'when the volume gets to 0' do
      before do
        envelope.write(0x11)
        envelope.trigger(before_tick: false)
      end

      it 'stays there' do
        expect { 3.times { envelope.tap(&:count).tap(&:prepare).move } }
          .to change(envelope, :volume).from(1).to(0)
      end
    end

    context 'when the volume gets to 15' do
      before do
        envelope.write(0xE9)
        envelope.trigger(before_tick: false)
      end

      it 'stays there' do
        expect { 3.times { envelope.tap(&:count).tap(&:prepare).move } }
          .to change(envelope, :volume).from(14).to(15)
      end
    end
  end

  describe '#count' do
    subject(:envelope) { described_class.new }

    context 'when the volume is about to move' do
      before do
        envelope.write(0xA1)
        envelope.trigger(before_tick: false)
        envelope.tap(&:count).prepare
      end

      it 'does not count for the move after it' do
        envelope.tap(&:count).move

        expect { envelope.tap(&:count).tap(&:prepare).move }.to change(envelope, :volume).from(9).to(8)
      end
    end
  end

  # The moments when a pace is written, in a note that had none: the ticks were counted all the same.
  describe '#prepare' do
    subject(:envelope) { described_class.new }

    before do
      envelope.write(0xA0)
      envelope.trigger(before_tick: false)
      8.times { envelope.tap(&:count).prepare }
      envelope.write(0xA3)
    end

    it 'does not wait for the whole of a pace that was written late', :aggregate_failures do
      envelope.prepare

      expect { envelope.move }.to change(envelope, :volume).from(10).to(9)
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
          2.times { envelope.tap(&:count).tap(&:prepare).move }
          envelope.write(0x08)
        end

        it('leaves the volume') { expect { envelope.rewrite(0x08) }.not_to change(envelope, :volume).from(15) }
      end

      # $50, $FF and $50: up 15 - 5 = 10, and down 16 - 10 = 6.
      context 'and it goes down' do
        before do
          envelope.write(0x50)
          envelope.trigger(before_tick: false)
        end

        it('adds 1') { expect { envelope.rewrite(0x50) }.to change(envelope, :volume).from(5).to(6) }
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

    context 'when the volume was about to move' do
      context 'and the new pace is 0' do
        before do
          envelope.write(0x59)
          envelope.trigger(before_tick: false)
          envelope.tap(&:count).prepare
          envelope.rewrite(0x58)
        end

        it('does not move any more') { expect { envelope.move }.not_to change(envelope, :volume).from(5) }
      end

      context 'and it was at the last volume' do
        before do
          envelope.write(0xF9)
          envelope.trigger(before_tick: false)
          envelope.tap(&:count).prepare
          envelope.rewrite(0xF8)
        end

        it('has got to the end') { expect { envelope.rewrite(0xF8) }.not_to change(envelope, :volume).from(15) }
      end
    end
  end
end
