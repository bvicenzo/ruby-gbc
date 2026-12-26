# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::ConstantsDigest do
  describe '.of' do
    let(:tables) { Module.new }

    before { stub_const('Tables', tables) }

    context 'when a value changes, however deep' do
      before { stub_const('Tables::Inner', Module.new) }

      it 'is another' do
        stub_const('Tables::Inner::STEPS', [1, 2])
        before = described_class.of(tables)
        stub_const('Tables::Inner::STEPS', [1, 3])

        expect(described_class.of(tables)).not_to eq(before)
      end
    end

    context 'when what changes is in a module that is left out' do
      before { stub_const('Tables::Outside', Module.new) }

      it 'is the same' do
        before = described_class.of(tables, except: [:Outside])
        stub_const('Tables::Outside::STEPS', [1, 2])

        expect(described_class.of(tables, except: [:Outside])).to eq(before)
      end
    end

    context 'when a constant is another name of a module from elsewhere' do
      before { stub_const('Tables::OTHER_NAME', Math) }

      it('does not look inside it') { expect(described_class.of(tables)).to eq(described_class.of(Module.new)) }
    end
  end
end
