# frozen_string_literal: true

require 'ruby/gbc/frontends/headless'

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
      digest = Ruby::Gbc::Frontends::FrameDigest.new
      [[1], [2]].each { |frame| [digest.method(:add), frontend.method(:present)].each { it.call(frame) } }

      expect(frontend.digest).to eq(digest.to_s)
    end
  end
end
