# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::ErrorSentence do
  describe '.of' do
    context 'when the system refused something, and says with which file' do
      it 'has the file and the reason, without the function of Ruby' do
        error = Errno::ENOENT.new('my - game.gb', 'rb_sysopen')

        expect(described_class.of(error)).to eq('my - game.gb: No such file or directory')
      end
    end

    context 'when the system refused something, and does not say with which file' do
      it { expect(described_class.of(Errno::ENOSPC.new)).to eq('No space left on device') }
    end

    context 'when the error is one of ours' do
      it('is its message, whole') { expect(described_class.of(Ruby::Gbc::Error.new('a - b'))).to eq('a - b') }
    end
  end

  describe '.reason' do
    context 'when the system refused something' do
      it('leaves the file out') { expect(described_class.reason(Errno::EACCES.new('x - a.gb'))).to eq('Permission denied') }
    end

    context 'when the error is one of ours' do
      it { expect(described_class.reason(Ruby::Gbc::Error.new('a - b'))).to eq('a - b') }
    end
  end
end
