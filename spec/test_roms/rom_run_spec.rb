# frozen_string_literal: true

RSpec.describe TestRoms::RomRun do
  describe '#result' do
    context 'when the ROM says nothing until the limit' do
      subject(:run) { described_class.new(cartridge, limit_in_frames: 2) }

      # JR -2, which jumps to itself.
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.with_program([[0x18, 0xFE]], length: 1)) }

      it { expect(run.result).to eq(TestRoms::RomResult.new(outcome: :no_answer, details: '')) }
    end

    # LD A, 'P'; LDH ($01), A; LD A, $81; LDH ($02), A, and so on would take a long program, so the text comes from the
    # cable itself.
    context 'when the ROM has sent its result through the serial port' do
      subject(:run) { described_class.new(cartridge, cable:, limit_in_frames: 2) }

      let(:cable) { TestRoms::SerialText.new }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.with_program([[0x18, 0xFE]], length: 1)) }

      before { "Passed\n".each_byte { |byte| cable.exchange(byte) } }

      it { expect(run.result).to eq(TestRoms::RomResult.new(outcome: :passed, details: "Passed\n")) }
    end

    context 'when the ROM reaches LD B, B with its result in the registers' do
      subject(:run) { described_class.new(cartridge, limit_in_frames: 2) }

      let(:cartridge) do
        program = [[0x06, 3], [0x0E, 5], [0x16, 8], [0x1E, 13], [0x26, 21], [0x2E, 34], [0x40]]

        Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.with_program(program, length: 7))
      end

      it { expect(run.result).to be_passed }
    end
  end
end
