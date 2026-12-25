# frozen_string_literal: true

require 'ruby/gbc/frontends/run_digest'

RSpec.describe Ruby::Gbc::Frontends::RunDigest do
  describe '#to_s' do
    subject(:digest) { described_class.new }

    let(:frames) { Array.new(3) { Array.new(160 * 144, 0x7FFF) } }

    before { frames.each { |frame| digest.add(frame) } }

    it 'is the SHA-256 of the colours of all the frames, with two bytes each, the low one first' do
      expect(digest.to_s).to eq(Digest::SHA256.hexdigest("\xFF\x7F".b * (160 * 144 * 3)))
    end

    it 'is another when one pixel of a frame in the middle changes' do
      other = described_class.new
      changed = frames[1].dup.tap { |frame| frame[12_345] = 0x7FFE }
      [frames[0], changed, frames[2]].each { |frame| other.add(frame) }

      expect(other.to_s).not_to eq(digest.to_s)
    end

    it 'takes samples too, with their sign' do
      sound = described_class.new.tap { |other| other.add([-2, 1]) }

      expect(sound.to_s).to eq(Digest::SHA256.hexdigest("\xFE\xFF\x01\x00".b))
    end

    it 'is another when the frames come in another order' do
      black = Array.new(160 * 144, 0)
      black_last = described_class.new.tap { |other| [frames[0], black].each { other.add(it) } }
      black_first = described_class.new.tap { |other| [black, frames[0]].each { other.add(it) } }

      expect(black_last.to_s).not_to eq(black_first.to_s)
    end
  end
end
