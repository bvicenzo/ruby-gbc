# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::MeasuringProcess do
  describe '#measure' do
    subject(:measuring_process) { described_class.new(process) }

    let(:process) { instance_double(BenchmarkTools::RubyProcess) }
    let(:workload) { FrameBenchmark::Workload.new(name: 'a-game', rom: 'a.gb', warm_up_frames: 1, measured_frames: 1) }
    let(:revision) { FrameBenchmark::Revision.new(name: 'before', root: '/elsewhere') }

    before do
      allow(process).to receive(:last_line).with('yjit', 'a-game', 'before', '/elsewhere').and_return(<<~JSON)
        {"workload":"a-game","configuration":"yjit","revision":"before","frame_seconds":[0.5],"jit_frame_seconds":[0.6],"digest":"ab","sound_digest":"ef"}
      JSON
    end

    it 'gives what the process measured, after telling it where the code is' do
      expect(measuring_process.measure(workload, 'yjit', revision))
        .to have_attributes(workload: 'a-game', revision: 'before', frame_seconds: [0.5])
    end
  end
end
