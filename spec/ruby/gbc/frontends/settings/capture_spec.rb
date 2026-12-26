# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/settings'

RSpec.describe Ruby::Gbc::Frontends::Settings::Capture do
  describe '#heard' do
    subject(:capture) { described_class.new(:a) }

    context 'when nothing is pressed for five seconds' do
      it 'gives up, and not before', :aggregate_failures do
        expect(Array.new(299) { capture.heard([]) }).to all(be_nil)
        expect(capture.heard([])).to eq(:nothing)
      end
    end

    context 'when two are pressed at once' do
      it('is the first') { expect(capture.heard(%w[x z])).to eq('x') }
    end
  end

  describe '#seconds_left' do
    subject(:capture) { described_class.new(:a) }

    it 'counts the second that goes on', :aggregate_failures do
      expect(capture.seconds_left).to eq(5)

      60.times { capture.heard([]) }
      expect(capture.seconds_left).to eq(4)
    end
  end
end
