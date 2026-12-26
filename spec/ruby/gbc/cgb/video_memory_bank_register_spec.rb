# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html#ff4f--vbk-cgb-mode-only-vram-bank
RSpec.describe Ruby::Gbc::Cgb::VideoMemoryBankRegister do
  describe '#write' do
    subject(:register) { described_class.new(bus:, video_memory:) }

    let(:bus) { instance_double(Ruby::Gbc::Bus, bank_changed: nil) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, select_bank: nil) }

    it 'keeps the bit of the bank, and shows that bank to the CPU', :aggregate_failures do
      register.write(0xFF4F, 0b0000_0011)

      expect(register.read(0xFF4F)).to eq(0b1111_1111)
      expect(video_memory).to have_received(:select_bank).with(1).ordered
      expect(bus).to have_received(:bank_changed).ordered
    end
  end
end
