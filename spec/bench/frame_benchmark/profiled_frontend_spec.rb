# frozen_string_literal: true

require 'vernier'

require_relative '../../../bench/frame_benchmark'

FrameBenchmark.load_emulator(FrameBenchmark::Revision::REPOSITORY)

RSpec.describe FrameBenchmark::ProfiledFrontend do
  describe '#present' do
    subject(:frontend) { described_class.new(workload, collector:) }

    let(:workload) do
      FrameBenchmark::Workload.new(name: 'king-of-fighters-95', rom: 'a.gb', warm_up_frames: 400, measured_frames: 2)
    end
    let(:collector) { instance_double(Vernier::Collector::TimeCollector, start: true) }

    context 'when the warm-up is not over' do
      before { 399.times { frontend.present([0]) } }

      it('does not start the profiler') { expect(collector).not_to have_received(:start) }
    end

    context 'when the warm-up is over' do
      before { 401.times { frontend.present([0]) } }

      it 'has started the profiler once, and goes on', :aggregate_failures do
        expect(collector).to have_received(:start).once
        expect(frontend).to have_attributes(paused?: false, closed?: false)
      end
    end

    context 'when all the frames were played' do
      before { 402.times { frontend.present([0]) } }

      it { expect(frontend).to be_closed }
    end
  end

  describe '#buttons' do
    subject(:frontend) { described_class.new(workload, collector:) }

    let(:workload) do
      FrameBenchmark::Workload.new(name: 'king-of-fighters-95', rom: 'a.gb', warm_up_frames: 400, measured_frames: 2)
    end
    let(:collector) { instance_double(Vernier::Collector::TimeCollector, start: true) }

    before { 401.times { frontend.present([0]) } }

    it('are those of the script in the frame that comes') { expect(frontend.buttons).to eq(Ruby::Gbc::Joypad::START) }
  end
end
