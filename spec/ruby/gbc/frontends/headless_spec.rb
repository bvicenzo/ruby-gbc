# frozen_string_literal: true

require 'ruby/gbc/frontends/headless'
require 'ruby/gbc/frontends/wav_file'

RSpec.describe Ruby::Gbc::Frontends::Headless do
  describe '#closed?' do
    subject(:frontend) { described_class.new(frames: 2, script: Ruby::Gbc::Joypad::Script.new([])) }

    it 'is true once it has presented all its frames', :aggregate_failures do
      expect { frontend.present([0]) }.not_to change(frontend, :closed?).from(false)
      expect { frontend.present([0]) }.to change(frontend, :closed?).to(true)
    end
  end

  describe '#buttons' do
    subject(:frontend) { described_class.new(frames: 9, script:) }

    let(:script) { Ruby::Gbc::Joypad::Script.parse('- { frame: 1, held: [start] }') }

    it 'has those of the script for the next frame, and the first is the 0' do
      expect { frontend.present([0]) }.to change(frontend, :buttons).from(0).to(Ruby::Gbc::Joypad::START)
    end
  end

  describe '#last_frame' do
    subject(:frontend) { described_class.new(frames: 2, script: Ruby::Gbc::Joypad::Script.new([])) }

    it 'is the last picture that it was given' do
      frontend.present([1])

      expect { frontend.present([2]) }.to change(frontend, :last_frame).from([1]).to([2])
    end
  end

  describe '#digest' do
    subject(:frontend) { described_class.new(frames: 2, script: Ruby::Gbc::Joypad::Script.new([])) }

    it 'is that of all the pictures' do
      digest = Ruby::Gbc::Frontends::RunDigest.new
      [[1], [2]].each { |frame| [digest.method(:add), frontend.method(:present)].each { it.call(frame) } }

      expect(frontend.digest).to eq(digest.to_s)
    end
  end

  describe '#play' do
    subject(:frontend) { described_class.new(frames: 2, script: Ruby::Gbc::Joypad::Script.new([]), recording:) }

    context 'when there is no recording' do
      let(:recording) { nil }

      it('only counts for the digest') { expect { frontend.play([1, 2]) }.to change(frontend, :sound_digest) }
    end

    context 'when there is a recording' do
      let(:recording) { instance_double(Ruby::Gbc::Frontends::WavFile, add: nil) }

      it 'hands the samples to it' do
        frontend.play([1, 2])

        expect(recording).to have_received(:add).with([1, 2])
      end
    end
  end

  describe '#sound_digest' do
    subject(:frontend) { described_class.new(frames: 2, script: Ruby::Gbc::Joypad::Script.new([])) }

    it 'is that of all the samples, and has nothing of the pictures' do
      digest = Ruby::Gbc::Frontends::RunDigest.new
      [[1, -1], [2, 2]].each { |samples| [digest.method(:add), frontend.method(:play)].each { it.call(samples) } }
      frontend.present([3])

      expect(frontend.sound_digest).to eq(digest.to_s)
    end
  end
end
