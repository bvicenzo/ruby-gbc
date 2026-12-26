# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::Shape do
  describe '.digest' do
    context 'when only the values are not the same' do
      it 'is the same' do
        expect(described_class.digest([Rational(1, 2), { key: 1.5 }, 'text']))
          .to eq(described_class.digest([Rational(3, 4), { other: nil }]))
      end
    end

    context 'when an object has one more variable' do
      let(:old) { Object.new }
      let(:new) { Object.new.tap { |object| object.instance_variable_set(:@something, 1) } }

      it('is another') { expect(described_class.digest(new)).not_to eq(described_class.digest(old)) }
    end

    context 'when an object deep inside is of another class' do
      it 'is another' do
        expect(described_class.digest([{ key: [Rational(1, 2)] }]))
          .not_to eq(described_class.digest([{ key: [Complex(1, 2)] }]))
      end
    end

    context 'when an object reaches itself' do
      let(:serpent) { [Rational(1, 2)].tap { |list| list << list } }

      it('looks at it once') { expect(described_class.digest(serpent)).to eq(described_class.digest([Rational(1, 2)])) }
    end

    context 'when a console has run' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.counting_in_its_ram) }
      let(:console) { Ruby::Gbc::Console.new(cartridge:, model: Ruby::Gbc::Cgb) }

      it 'is that of a new one' do
        expect { 2.times { console.run_frame } }.not_to(change { described_class.digest(console) })
      end
    end
  end
end
