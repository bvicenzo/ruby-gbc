# frozen_string_literal: true

require 'ruby/gbc/frontends/text_rows'

RSpec.describe Ruby::Gbc::Frontends::TextRows do
  describe '.of' do
    context 'when there is no text' do
      it { expect(described_class.of('', columns: 5)).to eq([]) }
    end

    context 'when the text fits' do
      it { expect(described_class.of('ab cd', columns: 5)).to eq(['ab cd']) }
    end

    context 'when the text has one letter too many' do
      it('breaks between the words') { expect(described_class.of('ab cde', columns: 5)).to eq(%w[ab cde]) }
    end

    context 'when a word is longer than a row' do
      it('breaks the word') { expect(described_class.of('abcdefg hi', columns: 5)).to eq(['abcde', 'fg hi']) }
    end
  end
end
