# frozen_string_literal: true

# The facts are in https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR23 and GB_IO_NR24, for revision E,
# and SameSuite's `channel_2_*` judge them. What is as on the DMG is in the spec of `Ruby::Gbc::Apu::Pulse`. So is when a
# new duty is heard, in which we do not follow SameBoy (plans/31-cgb-sound.md, decision 8).
#
# With the duty of 75%, the wave is low in its first step, and high in the 6 that come next. With a period of 0 a step
# lasts 8192 dots, with $700 it lasts 1024, and with $7FF it lasts 4.
RSpec.describe Ruby::Gbc::Cgb::Sound::Pulse do
  describe '#load_length' do
    subject(:channel) { described_class.new(1, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        dots_to_alignment: 0
      )
    end

    before { channel.load_length(63) }

    # https://gbdev.io/pandocs/Audio_Registers.html, the note about the power of the APU
    it 'does nothing, because there is no power' do
      channel.write(described_class::ENVELOPE, 0xF0, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)

      expect { channel.tick_length(100) }.not_to change(channel, :on?).from(true)
    end
  end

  describe '#turn_off_power' do
    subject(:channel) { described_class.new(1, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        dots_to_alignment: 0
      )
    end

    before do
      channel.write(described_class::LENGTH, 63, 0)
      channel.turn_off_power(0)
    end

    it 'loses the length' do
      channel.write(described_class::ENVELOPE, 0xF0, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)

      expect { channel.tick_length(100) }.not_to change(channel, :on?).from(true)
    end
  end

  describe '#write' do
    subject(:channel) { described_class.new(1, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        dots_to_alignment: 0
      )
    end

    before do
      channel.write(described_class::LENGTH, 0b1111_1111, 0)
      channel.write(described_class::ENVELOPE, 0xF0, 0)
    end

    context 'when a note starts after a silence' do
      context 'and a block of 4 dots starts with it' do
        before { channel.write(described_class::CONTROL, 0x87, 0) }

        it 'has its first step after 8 dots and the period' do
          channel.run(2000)

          expect(mixer).to have_received(:play).with(1, 15, 1032)
        end
      end

      context 'and a block of 4 dots starts 2 dots later' do
        before do
          allow(sequencer).to receive(:dots_to_alignment).with(2).and_return(2)
          channel.write(described_class::CONTROL, 0x87, 2)
        end

        it 'waits for the block too' do
          channel.run(2000)

          expect(mixer).to have_received(:play).with(1, 15, 1036)
        end
      end

      # A step of 8192 dots ends at 8200, and the counter gets to its half 4096 dots before.
      context 'and the counter was in its first half when the note before ended' do
        before do
          channel.write(described_class::CONTROL, 0xC0, 0)
          channel.run(4103)
          channel.tick_length(4103)
          channel.write(described_class::CONTROL, 0x80, 9000)
        end

        it 'leaves the wave where it was' do
          channel.write(described_class::ENVELOPE, 0xF0, 9001)

          expect(mixer).to have_received(:play).with(1, 0, 9001)
        end
      end

      context 'and the counter was in its second half when the note before ended' do
        before do
          channel.write(described_class::CONTROL, 0xC0, 0)
          channel.run(4104)
          channel.tick_length(4104)
        end

        it 'takes the wave a step ahead, which is only heard when something else changes', :aggregate_failures do
          channel.write(described_class::CONTROL, 0x80, 9000)
          channel.write(described_class::ENVELOPE, 0xF0, 9001)

          expect(mixer).to have_received(:play).with(1, 0, 9000)
          expect(mixer).to have_received(:play).with(1, 15, 9001)
        end

        it 'leaves the wave where it was, if the new period is in the second half too' do
          channel.write(described_class::CONTROL, 0x84, 9000)
          channel.write(described_class::ENVELOPE, 0xF0, 9001)

          expect(mixer).to have_received(:play).with(1, 0, 9001)
        end
      end

      context 'and the converter lost its power after the note before ended in the second half' do
        before do
          channel.write(described_class::CONTROL, 0xC0, 0)
          channel.run(4104)
          channel.tick_length(4104)
          channel.write(described_class::ENVELOPE, 0x00, 5000)
          channel.write(described_class::ENVELOPE, 0xF0, 5000)
          channel.write(described_class::CONTROL, 0x80, 9000)
        end

        it 'takes the wave a step ahead too' do
          channel.write(described_class::ENVELOPE, 0xF0, 9001)

          expect(mixer).to have_received(:play).with(1, 15, 9001)
        end
      end

      context 'and the converter ended the note before in the second half' do
        before do
          channel.write(described_class::CONTROL, 0x80, 0)
          channel.run(4104)
          channel.write(described_class::ENVELOPE, 0x00, 4104)
          channel.write(described_class::ENVELOPE, 0xF0, 4104)
          channel.write(described_class::CONTROL, 0x80, 9000)
        end

        it 'takes the wave a step ahead too' do
          channel.write(described_class::ENVELOPE, 0xF0, 9001)

          expect(mixer).to have_received(:play).with(1, 15, 9001)
        end
      end
    end

    context 'when a note starts during another' do
      before { channel.write(described_class::CONTROL, 0x80, 0) }

      # The hardware looks 2 dots ahead: the counter gets to its half at 4104.
      context 'and the counter is in its first half' do
        before { channel.run(4100) }

        it 'leaves the wave where it was' do
          channel.write(described_class::CONTROL, 0x80, 4100)

          expect(mixer).to have_received(:play).with(1, 0, 4100)
        end
      end

      context 'and the counter is in its second half' do
        before { channel.run(4102) }

        it 'takes the wave a step ahead, and is heard at once' do
          channel.write(described_class::CONTROL, 0x80, 4102)

          expect(mixer).to have_received(:play).with(1, 15, 4102)
        end
      end
    end

    # The first step of a note waits 8 dots, with the counter still at the period. Before the end of the wait the
    # hardware looks 4 dots ahead, so $3FF is in the second half already.
    context 'when a note starts before the wait of another ends' do
      context 'and the period of the other is in the first half' do
        before do
          channel.write(described_class::PERIOD_LOW, 0xFE, 0)
          channel.write(described_class::CONTROL, 0x83, 0)
        end

        it 'leaves the wave where it was' do
          channel.write(described_class::CONTROL, 0x80, 4)

          expect(mixer).to have_received(:play).with(1, 0, 4)
        end
      end

      context 'and the period of the other is in the second half' do
        before do
          channel.write(described_class::PERIOD_LOW, 0xFF, 0)
          channel.write(described_class::CONTROL, 0x83, 0)
        end

        it 'takes the wave a step ahead' do
          channel.write(described_class::CONTROL, 0x80, 4)

          expect(mixer).to have_received(:play).with(1, 15, 4)
        end

        it 'does so also when the wait ends with it' do
          channel.write(described_class::CONTROL, 0x80, 8)

          expect(mixer).to have_received(:play).with(1, 15, 8)
        end
      end
    end

    # With the duty of 25% the wave is high only in the last step, which is the seventh to come, and in the first.
    context 'when a note starts together with a step of another' do
      before do
        channel.write(described_class::LENGTH, 0b0100_0000, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(1032 + (6 * 1024))
        channel.write(described_class::CONTROL, 0x80, 1032 + (6 * 1024))
      end

      it 'does not take another' do
        channel.run(1032 + (6 * 1024) + 4 + 8192)

        expect(mixer).to have_received(:play).with(1, 15, 1032 + (6 * 1024) + 4 + 8192)
      end
    end

    context 'when a note goes to the highest period before the first step of another' do
      before do
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x86, 0)
      end

      it 'waits 4 dots more' do
        channel.write(described_class::CONTROL, 0x87, 100)
        channel.run(112)

        expect(mixer).to have_received(:play).with(1, 15, 112)
      end
    end

    # With the duty of 75%, the first step to come is high.
    context 'when a note goes to the highest period before the first step of another, which came after a third' do
      before do
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(12)
        channel.write(described_class::CONTROL, 0x86, 12)
      end

      it 'waits as always, because the wave was heard' do
        channel.write(described_class::CONTROL, 0x87, 20)
        channel.run(28)

        expect(mixer).to have_received(:play).with(1, 15, 28)
      end
    end

    context 'when a note with the highest period starts before the first step of another like it' do
      before do
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
      end

      it 'waits as always' do
        channel.write(described_class::CONTROL, 0x87, 8)
        channel.run(16)

        expect(mixer).to have_received(:play).with(1, 15, 16)
      end
    end

    context 'when the period changes during a step' do
      before do
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(1034)
        channel.write(described_class::PERIOD_LOW, 0xFF, 1034)
      end

      it 'uses the new one after the step', :aggregate_failures do
        channel.run(2060)

        expect(mixer).not_to have_received(:play).with(1, 15, 1038)
        expect(mixer).to have_received(:play).with(1, 15, 2056)
        expect(mixer).to have_received(:play).with(1, 15, 2060)
      end
    end

    context 'when the period changes together with a step' do
      before do
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(1032)
        channel.write(described_class::PERIOD_LOW, 0xFF, 1032)
      end

      it 'uses the new one at once' do
        channel.run(1036)

        expect(mixer).to have_received(:play).with(1, 15, 1036)
      end
    end

    # The step at 1032 is high, and the one before is low.
    context 'when the period goes from $7xx to less' do
      before { channel.write(described_class::CONTROL, 0x87, 0) }

      context 'and no step came yet' do
        it 'goes on' do
          channel.write(described_class::CONTROL, 0x06, 9)
          channel.run(1032)

          expect(mixer).to have_received(:play).with(1, 15, 1032)
        end
      end

      context 'and a step came more than 2 dots ago' do
        it 'goes on' do
          channel.run(1036)
          channel.write(described_class::CONTROL, 0x06, 1036)
          channel.write(described_class::ENVELOPE, 0xF0, 1040)

          expect(mixer).to have_received(:play).with(1, 15, 1040)
        end
      end

      context 'and a step came 2 dots ago' do
        it 'undoes the step, which is heard when something else changes' do
          channel.run(1034)
          channel.write(described_class::CONTROL, 0x06, 1034)
          channel.write(described_class::ENVELOPE, 0xF0, 1040)

          expect(mixer).to have_received(:play).with(1, 0, 1040)
        end

        it 'does so also when the period already changed in that step' do
          channel.run(1034)
          channel.write(described_class::PERIOD_LOW, 0x80, 1034)
          channel.write(described_class::CONTROL, 0x06, 1034)
          channel.write(described_class::ENVELOPE, 0xF0, 1040)

          expect(mixer).to have_received(:play).with(1, 0, 1040)
        end
      end
    end
  end

  describe '#run' do
    subject(:channel) { described_class.new(1, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        dots_to_alignment: 0
      )
    end

    # On the DMG the wave goes on: it would be at the step 7, and then at the step 0, which are low.
    context 'when the note ended' do
      before do
        channel.write(described_class::LENGTH, 0b1111_1111, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::CONTROL, 0xC7, 0)
        channel.tick_length(4)
        channel.run(8 + (7 * 1024))
        channel.write(described_class::CONTROL, 0x87, 8 + (7 * 1024))
      end

      it 'stops the wave' do
        channel.run(16 + (8 * 1024))

        expect(mixer).to have_received(:play).with(1, 15, 16 + (8 * 1024))
      end
    end
  end
end
