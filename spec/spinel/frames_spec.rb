# frozen_string_literal: true

require_relative '../../bench/frame_benchmark'

RSpec.describe 'spinel/frames.rb', type: :system do
  describe 'its last line' do
    let(:process) { BenchmarkTools::RubyProcess.new(File.expand_path('../../spinel/frames.rb', __dir__)) }

    context 'when there is no workload with the name' do
      it 'fails, and says so', :aggregate_failures do
        failure = raise_error(BenchmarkTools::FailedRun, 'the benchmark failed: frames.rb yjit no-game now')

        expect { expect { process.last_line('yjit', 'no-game', 'now') }.to failure }
          .to output(/\Athere is no workload "no-game"/).to_stderr_from_any_process
      end
    end

    context 'when there is a workload with the name', :slow, test_rom: 'scribbltests/fairylake/fairylake.gb' do
      let(:workload) { FrameBenchmark::Workload.chosen('fairylake').first }
      let(:revision) { FrameBenchmark::Revision.current }

      it 'is a measurement with the pictures and the sound that bench/frames.rb gets' do
        expected = FrameBenchmark::MeasuringProcess.new.measure(workload, 'yjit', revision)

        expect(FrameBenchmark::MeasuringProcess.new(process).measure(workload, 'yjit', revision))
          .to have_attributes(
            workload: 'fairylake',
            configuration: 'yjit',
            revision: 'now',
            digest: expected.digest,
            sound_digest: expected.sound_digest
          )
      end
    end
  end
end
