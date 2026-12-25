# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/frame_benchmark'

FrameBenchmark.load_emulator(FrameBenchmark::Revision::REPOSITORY)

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

    it 'gives the time of the frames that come after the warm-up, and the digest of all of them', :aggregate_failures do
      measurement = session.measure('yjit', revision: 'now')

      expect(measurement)
        .to have_attributes(workload: 'a-game', configuration: 'yjit', revision: 'now', frame_seconds: [123, 125])
      expect(measurement.digest).to match(/\A\h{64}\z/)
    end

    it 'starts the JIT of the configuration, once' do
      session.measure('yjit', revision: 'now')

      expect(BenchmarkTools::Configuration).to have_received(:start_jit).with('yjit').once
    end
  end
end
