# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html#ff70--wbksvbk-cgb-mode-only-wram-bank
RSpec.describe Ruby::Gbc::Cgb::WorkRamBankRegister do
  describe '#write' do
    subject(:register) { described_class.new(bus:) }

    let(:bus) { instance_double(Ruby::Gbc::Bus, select_work_ram_bank: nil) }

    it 'keeps the three bits of the bank, and tells the bus only them', :aggregate_failures do
      register.write(0xFF70, 0b1111_1101)

      expect(register.read(0xFF70)).to eq(0b1111_1101)
      expect(bus).to have_received(:select_work_ram_bank).with(0b0000_0101)
    end
  end
end
