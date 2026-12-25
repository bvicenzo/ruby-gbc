# frozen_string_literal: true

# https://gbdev.io/pandocs/Audio_details.html#audio-digital-outputs-cgb-only
RSpec.describe Ruby::Gbc::Cgb::SoundLevels do
  describe '#read' do
    subject(:sound_levels) { described_class.new(apu) }

    let(:apu) { instance_double(Ruby::Gbc::Apu) }

    before { allow(apu).to receive(:level_of) { |channel| [0x1, 0x2, 0x3, 0x4][channel] } }

    context 'when the address is that of PCM12' do
      it('has the second channel over the first') { expect(sound_levels.read(0xFF76)).to eq(0x21) }
    end

    context 'when the address is that of PCM34' do
      it('has the fourth channel over the third') { expect(sound_levels.read(0xFF77)).to eq(0x43) }
    end
  end

  describe '#write' do
    subject(:sound_levels) { described_class.new(apu) }

    let(:apu) { instance_double(Ruby::Gbc::Apu, level_of: 0xF) }

    it 'changes nothing' do
      expect { sound_levels.write(0xFF76, 0x00) }.not_to(change { sound_levels.read(0xFF76) })
    end
  end
end
