# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/volume'

RSpec.describe Ruby::Gbc::Frontends::Volume do
  describe '#down' do
    context 'when there is no sound to take away' do
      it { expect(described_class.new(percent: 0).down.percent).to eq(0) }
    end

    context 'when there is some' do
      it('has one level less') { expect(described_class.new(percent: 100).down.percent).to eq(90) }
    end

    context 'when it is muted' do
      it('is not any more') { expect(described_class.new(muted: true).down.muted).to be(false) }
    end
  end

  describe '#up' do
    context 'when it is as loud as it can be' do
      it { expect(described_class.new(percent: 100).up.percent).to eq(100) }
    end

    context 'when it is not' do
      it('has one level more') { expect(described_class.new(percent: 0).up.percent).to eq(10) }
    end

    context 'when it is muted' do
      it('is not any more') { expect(described_class.new(muted: true).up.muted).to be(false) }
    end
  end

  describe '#toggle_mute' do
    it 'goes away and comes back, at the same level' do
      volume = described_class.new(percent: 30)

      expect(volume.toggle_mute.toggle_mute).to eq(volume)
    end
  end

  describe '#gain' do
    context 'when it is muted' do
      it { expect(described_class.new(muted: true).gain).to eq(0.0) }
    end

    context 'when it is as loud as it can be' do
      it('leaves the samples as they are') { expect(described_class.new.gain).to eq(1.0) }
    end

    context 'when it is at half' do
      it('is a quarter, which sounds like half') { expect(described_class.new(percent: 50).gain).to eq(0.25) }
    end
  end

  describe '#to_s' do
    context 'when it is muted' do
      it { expect(described_class.new(muted: true).to_s).to eq('no sound') }
    end

    context 'when it is not' do
      it { expect(described_class.new(percent: 70).to_s).to eq('volume 70%') }
    end
  end
end
