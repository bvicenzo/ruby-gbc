# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/frame_benchmark'

FrameBenchmark.load_emulator(BenchmarkTools::REPOSITORY)

RSpec.describe FrameBenchmark::Session do
  describe '#measure' do
    subject(:session) { described_class.new(workload, clock:) }

    let(:directory) { Dir.mktmpdir }
    let(:rom) { File.join(directory, 'rom.gb') }
    let(:workload) { FrameBenchmark::Workload.new(name: 'a-game', rom:, warm_up_frames: 61, measured_frames: 2) }
    # Each time that it is asked, a second more than before has passed: the frame N takes 2N + 1 seconds.
    let(:clock) { (1..).lazy.map { |question| question * (question - 1) / 2 }.each_entry.method(:next).to_proc }

    before do
      File.binwrite(rom, RomImage.with_program([[0x18, 0xFE]], length: 1))
      allow(BenchmarkTools::Configuration).to receive(:start_jit)
    end

    after { FileUtils.remove_entry(directory) }

    context 'when the emulator is that of now' do
      it 'gives the time of the measured frames and of those that the JIT ran in, and the digests of all' do
        headless = Ruby::Gbc::Frontends::Headless.new(frames: 63, script: Ruby::Gbc::Joypad::Script.new([]))
        workload.play(headless, 'yjit')

        expect(session.measure('yjit', revision: 'now')).to have_attributes(
          workload: 'a-game',
          configuration: 'yjit',
          revision: 'now',
          frame_seconds: [123, 125],
          jit_frame_seconds: [121, 123, 125],
          digest: headless.digest,
          sound_digest: headless.sound_digest
        )
      end

      it 'starts the JIT of the configuration, once' do
        session.measure('yjit', revision: 'now')

        expect(BenchmarkTools::Configuration).to have_received(:start_jit).with('yjit').once
      end
    end

    # That of before plan 22, when `bench:compare` measures it.
    context 'when the emulator gives no digest of the sound' do
      let(:old_frontend) { instance_double(Ruby::Gbc::Frontends::Headless, digest: 'ab') }

      before do
        allow(Ruby::Gbc::Frontends::Headless).to receive(:new).and_return(old_frontend)
        allow(old_frontend).to receive(:closed?).and_return(true)
      end

      it('has none') { expect(session.measure('yjit', revision: 'before').sound_digest).to be_nil }
    end
  end
end
