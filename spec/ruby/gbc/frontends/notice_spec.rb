# frozen_string_literal: true

require 'ruby/gbc/frontends/notice'

RSpec.describe Ruby::Gbc::Frontends::Notice do
  describe '#next_text' do
    subject(:notice) { described_class.new }

    context 'when nothing was shown' do
      it { expect(notice.next_text).to be_nil }
    end

    context 'when a sentence was shown' do
      before { notice.show('saved') }

      it('has it for 120 frames') { expect(Array.new(121) { notice.next_text }).to eq([*['saved'] * 120, nil]) }
    end

    context 'when another sentence comes before the end of the first' do
      before do
        notice.show('saved')
        100.times { notice.next_text }
        notice.show('loaded')
      end

      it 'has only the new one, for as long' do
        expect(Array.new(121) { notice.next_text }).to eq([*['loaded'] * 120, nil])
      end
    end
  end
end
