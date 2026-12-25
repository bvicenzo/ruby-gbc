# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_Registers.html#sound-channel-3--wave-output and
# https://gbdev.io/pandocs/Audio_details.html#wave-channel-ch3. A step of the wave lasts 2 dots for each unit from the
# period to 2048, so with a period of $7F0 it lasts 32 dots. The first step of a note lasts 6 dots more
# (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, sample_countdown of GB_IO_NR34), so it ends at the dot 38.
RSpec.describe Ruby::Gbc::Apu::Wave do
  describe '#write' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    context 'when a note starts' do
      context 'but the converter is off' do
        before { channel.write(described_class::CONTROL, 0x80, 0) }

        it { expect(channel).not_to be_on }
      end

      context 'and the converter is on' do
        before do
          channel.write(described_class::CONVERTER, 0x80, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
        end

        it { expect(channel).to be_on }
      end
    end

    context 'when the converter is turned on with no note' do
      before { channel.write(described_class::CONVERTER, 0x80, 8) }

      it 'plays a digital 0', :aggregate_failures do
        expect(channel).not_to be_on
        expect(mixer).to have_received(:play).with(2, 0, 8)
      end
    end

    context 'when the converter is turned off during a note' do
      before do
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.write(described_class::CONVERTER, 0x7F, 8)
      end

      it 'ends the note, and disconnects the channel', :aggregate_failures do
        expect(channel).not_to be_on
        expect(mixer).to have_received(:disconnect).with(2, 8)
      end
    end

    context 'when the level changes with the converter off' do
      before { channel.write(described_class::LEVEL, 0b0010_0000, 0) }

      it('gives nothing to the mixer') { expect(mixer).not_to have_received(:play) }
    end

    # The samples of the wave are 15 and 12, and the first one that is read is the second.
    context 'when the level changes during a note' do
      before do
        channel.write_ram(0, 0xFC, 0)
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::LEVEL, 0b0010_0000, 0)
        channel.write(described_class::PERIOD_LOW, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(38)
      end

      context 'and it goes to nothing' do
        before { channel.write(described_class::LEVEL, 0b0000_0000, 40) }

        it('is silent at once') { expect(mixer).to have_received(:play).with(2, 0, 40) }
      end

      context 'and it goes to a quarter' do
        before { channel.write(described_class::LEVEL, 0b0110_0000, 40) }

        it('plays a quarter of the sample at once') { expect(mixer).to have_received(:play).with(2, 3, 40) }
      end

      context 'and it goes to a half' do
        before { channel.write(described_class::LEVEL, 0b0100_0000, 40) }

        it('plays a half of the sample at once') { expect(mixer).to have_received(:play).with(2, 6, 40) }
      end

      context 'and it stays whole' do
        before { channel.write(described_class::LEVEL, 0b0010_0000, 40) }

        it('plays the whole sample') { expect(mixer).to have_received(:play).with(2, 12, 40) }
      end
    end

    # The DMG only (https://gbdev.io/pandocs/Audio_details.html#obscure-behavior). A period of $7FE makes a step of 4
    # dots, and the first ends at the dot 10.
    context 'when a second note starts' do
      let(:wave) { Array.new(16) { |position| position * 0x11 } }

      before do
        wave.each_with_index { |byte, position| channel.write_ram(position, byte, 0) }
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::PERIOD_LOW, 0xFE, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
      end

      context 'but the first is over' do
        before do
          channel.write(described_class::CONVERTER, 0x00, 16)
          channel.write(described_class::CONVERTER, 0x80, 16)
          channel.write(described_class::CONTROL, 0x87, 16)
          channel.write(described_class::CONVERTER, 0x00, 16)
        end

        it('leaves the wave as it was') { expect(Array.new(16) { channel.read_ram(it, 20) }).to eq(wave) }
      end

      context 'and the first is not about to read the wave' do
        before do
          channel.run(18)
          channel.write(described_class::CONTROL, 0x87, 18)
          channel.write(described_class::CONVERTER, 0x00, 18)
        end

        it('leaves the wave as it was') { expect(Array.new(16) { channel.read_ram(it, 20) }).to eq(wave) }
      end

      # The step that comes at the dot 18 is the third, and reads the byte 1.
      context 'and the first is about to read one of the first 4 bytes' do
        before do
          channel.run(16)
          channel.write(described_class::CONTROL, 0x87, 16)
          channel.write(described_class::CONVERTER, 0x00, 16)
        end

        it 'takes that byte to the start of the wave' do
          expect(Array.new(16) { channel.read_ram(it, 20) }).to eq([0x11, *wave.drop(1)])
        end
      end

      # The step that comes at the dot 46 is the tenth, and reads the byte 5.
      context 'and the first is about to read another' do
        before do
          channel.run(44)
          channel.write(described_class::CONTROL, 0x87, 44)
          channel.write(described_class::CONVERTER, 0x00, 44)
        end

        it 'takes the 4 bytes around it to the start of the wave' do
          expect(Array.new(16) { channel.read_ram(it, 48) }).to eq([0x44, 0x55, 0x66, 0x77, *wave.drop(4)])
        end
      end

      # https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR34. The byte before was the $44.
      context 'and the first is about to read another, and it is heard' do
        before do
          channel.write(described_class::LEVEL, 0b0010_0000, 0)
          channel.run(52)
          channel.write(described_class::CONTROL, 0x87, 52)
        end

        it('starts with the new first byte') { expect(mixer).to have_received(:play).with(2, 0x4, 52) }
      end
    end
  end

  describe '#run' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    context 'when there is no note' do
      it 'plays nothing' do
        channel.run(1000)

        expect(mixer).not_to have_received(:play)
      end
    end

    context 'when a note plays' do
      before do
        channel.write_ram(0, 0x12, 0)
        channel.write_ram(1, 0x34, 0)
        channel.write_ram(15, 0xEF, 0)
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::LEVEL, 0b0010_0000, 0)
        channel.write(described_class::PERIOD_LOW, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
      end

      # The first sample of the wave only comes when the wave starts again.
      it 'gives the samples in order, from the second', :aggregate_failures do
        channel.run(38 + (33 * 32))

        expect(mixer).to have_received(:play).with(2, 2, 38).ordered
        expect(mixer).to have_received(:play).with(2, 3, 38 + 32).ordered
        expect(mixer).to have_received(:play).with(2, 4, 38 + (2 * 32)).ordered
        expect(mixer).to have_received(:play).with(2, 15, 38 + (30 * 32)).ordered
        expect(mixer).to have_received(:play).with(2, 1, 38 + (31 * 32)).ordered
        expect(mixer).to have_received(:play).with(2, 2, 38 + (32 * 32)).ordered
      end

      it 'takes no step before its time' do
        channel.run(37)

        expect(mixer).not_to have_received(:play).with(2, 2, anything)
      end

      it 'starts another note with the last sample that was read, from its high half' do
        channel.run(38 + 32)
        channel.write(described_class::CONTROL, 0x87, 80)

        expect(mixer).to have_received(:play).with(2, 3, 80)
      end
    end

    # Nobody hears it, so it is not worth the time of every step.
    context 'when a note plays at the level 0' do
      before do
        channel.write_ram(2, 0x56, 0)
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::LEVEL, 0b0000_0000, 0)
        channel.write(described_class::PERIOD_LOW, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(38 + (36 * 32))
      end

      it 'keeps its place in the wave' do
        channel.write(described_class::LEVEL, 0b0010_0000, 38 + (36 * 32))

        expect(mixer).to have_received(:play).with(2, 6, 38 + (36 * 32))
      end
    end
  end

  describe '#read_ram' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    before do
      channel.write_ram(0, 0x12, 0)
      channel.write_ram(5, 0xAB, 0)
    end

    context 'when no note plays' do
      it('gives the byte') { expect(channel.read_ram(5, 0)).to eq(0xAB) }
    end

    # The DMG only.
    context 'when a note plays' do
      before do
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::PERIOD_LOW, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
      end

      context 'but the channel is not reading the wave at that dot' do
        before { channel.run(40) }

        it('has nothing to give') { expect(channel.read_ram(5, 40)).to eq(0xFF) }
      end

      context 'and the channel is reading the wave at that dot' do
        before { channel.run(38) }

        it('gives the byte that the channel reads') { expect(channel.read_ram(5, 38)).to eq(0x12) }
      end
    end
  end

  describe '#write_ram' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    # The DMG only.
    context 'when a note plays' do
      before do
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::PERIOD_LOW, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
      end

      context 'but the channel is not reading the wave at that dot' do
        before do
          channel.run(40)
          channel.write_ram(5, 0xAB, 40)
          channel.write(described_class::CONVERTER, 0x00, 44)
        end

        it('is lost') { expect(Array.new(16) { channel.read_ram(it, 44) }).to all(be_zero) }
      end

      context 'and the channel is reading the wave at that dot' do
        before do
          channel.run(38)
          channel.write_ram(5, 0xAB, 38)
          channel.write(described_class::CONVERTER, 0x00, 44)
        end

        it 'goes to the byte that the channel reads' do
          expect(Array.new(16) { channel.read_ram(it, 44) }).to eq([0xAB, *Array.new(15, 0)])
        end
      end
    end
  end

  describe '#tick_length' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    # The length of this channel has 8 bits, and the longest is 256.
    before do
      channel.write(described_class::LENGTH, 128, 0)
      channel.write(described_class::CONVERTER, 0x80, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)
      127.times { channel.tick_length(100) }
    end

    it('ends the note') { expect { channel.tick_length(200) }.to change(channel, :on?).from(true).to(false) }
  end

  describe '#turn_off_power' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    before do
      channel.write_ram(0, 0x9A, 0)
      channel.write(described_class::CONVERTER, 0x80, 0)
      channel.write(described_class::LEVEL, 0b0010_0000, 0)
      channel.write(described_class::PERIOD_LOW, 0xF0, 0)
      channel.write(described_class::CONTROL, 0x87, 0)
      channel.run(38)
      channel.turn_off_power(50)
    end

    # https://gbdev.io/pandocs/Audio_Registers.html#ff26--audena-audio-master-control
    it 'ends the note, and keeps the wave', :aggregate_failures do
      expect(channel).not_to be_on
      expect(mixer).to have_received(:disconnect).with(2, 50)
      expect(channel.read_ram(0, 50)).to eq(0x9A)
    end

    it 'forgets the last sample that was read' do
      channel.write(described_class::CONVERTER, 0x80, 60)
      channel.write(described_class::LEVEL, 0b0010_0000, 60)
      channel.write(described_class::CONTROL, 0x80, 60)

      expect(mixer).not_to have_received(:play).with(2, 1.., 60)
    end
  end
end
