# frozen_string_literal: true

# 154 lines of 456 dots: https://gbdev.io/pandocs/Rendering.html
RSpec.describe TestRoms::LineCounter do
  describe '#read' do
    subject(:line) { described_class.new(clock) }

    context 'when the first line did not end yet' do
      let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 455) }

      it { expect(line.read(0xFF44)).to eq(0) }
    end

    context 'when the first line has just ended' do
      let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 456) }

      it { expect(line.read(0xFF44)).to eq(1) }
    end

    context 'when the last line did not end yet' do
      let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 70_223) }

      it { expect(line.read(0xFF44)).to eq(153) }
    end

    context 'when a frame has just ended' do
      let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 70_224) }

      it { expect(line.read(0xFF44)).to eq(0) }
    end
  end

  # A program cannot change the line.
  describe '#write' do
    subject(:line) { described_class.new(instance_double(Ruby::Gbc::Bus, elapsed_dots: 456)) }

    it { expect { line.write(0xFF44, 0x90) }.not_to(change { line.read(0xFF44) }) }
  end
end
