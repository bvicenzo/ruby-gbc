# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

FrameBenchmark.load_emulator(BenchmarkTools::REPOSITORY)

RSpec.describe FrameBenchmark::TimedFrontend do
  describe '#paused?' do
    subject(:timed_frontend) { described_class.new(frontend, clock: BenchmarkTools::CLOCK) }

    let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, paused?: paused) }

    context 'when the other frontend is paused' do
      let(:paused) { true }

      it { is_expected.to be_paused }
    end

    context 'when the other frontend is not paused' do
      let(:paused) { false }

      it { is_expected.not_to be_paused }
    end
  end

  describe '#present' do
    subject(:timed_frontend) { described_class.new(frontend, clock:) }

    let(:frontend) { Ruby::Gbc::Frontends::Headless.new(frames: 2, script: Ruby::Gbc::Joypad::Script.new([])) }
    # What each question to the clock gets: the start and the end of a frame, and then of another.
    let(:clock) { [1.0, 1.5, 7.0, 7.25].each.method(:next).to_proc }

    it 'takes the time from the question about the buttons, and leaves out what comes between two frames' do
      2.times { [timed_frontend.buttons, timed_frontend.present([0])] }

      expect(timed_frontend.frame_seconds).to eq([0.5, 0.25])
    end

    # The driver plays the sound first, but that of before plan 22 plays none.
    it 'takes no time again after the sound of the frame' do
      2.times { [timed_frontend.buttons, timed_frontend.play([0, 0]), timed_frontend.present([0])] }

      expect(timed_frontend.frame_seconds).to eq([0.5, 0.25])
    end

    it 'hands the sound to the other frontend' do
      timed_frontend.buttons

      expect { timed_frontend.play([1, 1]) }.to change(frontend, :sound_digest)
    end

    it 'hands the picture to the other frontend, which says when to stop' do
      expect { 2.times { [timed_frontend.buttons, timed_frontend.present([0])] } }
        .to change(timed_frontend, :closed?).from(false).to(true).and change(frontend, :digest)
    end
  end
end
