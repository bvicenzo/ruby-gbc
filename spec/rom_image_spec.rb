# frozen_string_literal: true

RSpec.describe RomImage do
  describe '.with_program' do
    # Where the header ends: https://gbdev.io/pandocs/The_Cartridge_Header.html
    context 'when the program has more instructions than were given' do
      it 'repeats them in order, from the first address after the header' do
        image = described_class.with_program([[0x3E, 0x12], [0x04]], length: 5)

        expect(image.byteslice(0x0150, 9).bytes).to eq([0x3E, 0x12, 0x04, 0x3E, 0x12, 0x04, 0x3E, 0x12, 0x00])
      end
    end

    context 'when the program has fewer instructions than were given' do
      it 'takes only the first ones' do
        image = described_class.with_program([[0x3E, 0x12], [0x04]], length: 1)

        expect(image.byteslice(0x0150, 3).bytes).to eq([0x3E, 0x12, 0x00])
      end
    end
  end

  describe '.saying' do
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(described_class.saying('Hi')) }
    let(:cable) { TestRoms::SerialText.new }

    it 'has a program that sends the text through the serial port' do
      console = Ruby::Gbc::Console.new(cartridge:, link: cable)
      console.run_frame

      expect(cable.text).to eq('Hi')
    end
  end
end
