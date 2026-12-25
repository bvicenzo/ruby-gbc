# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require 'vernier'

require_relative '../../../bench/frame_benchmark'

FrameBenchmark.load_emulator(FrameBenchmark::Revision::REPOSITORY)

RSpec.describe FrameBenchmark::Profile do
  describe '#samples' do
    subject(:profile) { described_class.new(workload, collector:) }

    let(:directory) { Dir.mktmpdir }
    let(:rom) { File.join(directory, 'rom.gb') }
    let(:workload) { FrameBenchmark::Workload.new(name: 'a-game', rom:, warm_up_frames: 2, measured_frames: 3) }
    let(:collector) { instance_double(Vernier::Collector::TimeCollector, start: true, stop: collected) }
    let(:collected) { instance_double(Vernier::Result) }
    let(:stack) { Vernier::StackTableHelpers::Stack }
    let(:addition) { instance_double(Vernier::StackTableHelpers::Frame, label: 'Integer#+', filename: '<cfunc>') }
    let(:read) do
      instance_double(
        Vernier::StackTableHelpers::Frame,
        label: 'Ruby::Gbc::Bus#read',
        filename: '/any/lib/ruby/gbc/bus.rb'
      )
    end
    let(:benchmark) do
      instance_double(Vernier::StackTableHelpers::Frame, label: 'Array#each', filename: '/bench/frames.rb')
    end

    before do
      File.binwrite(rom, RomImage.with_program([[0x18, 0xFE]], length: 1))
      allow(BenchmarkTools::Configuration).to receive(:start_jit)
      allow(collected).to receive(:each_sample)
        .and_yield(instance_double(stack, frames: [addition, read, benchmark]), 2)
        .and_yield(instance_double(stack, frames: [read, benchmark]), 1)
        .and_yield(instance_double(stack, frames: [addition, read]), 4)
        .and_yield(instance_double(stack, frames: [benchmark]), 5)
    end

    after { FileUtils.remove_entry(directory) }

    it 'adds up where the processor was, and gives what Ruby itself did to the part that asked for it' do
      expect(profile.samples('yjit')).to contain_exactly(
        FrameBenchmark::ProfileSample.new(component: 'bus', code: 'Integer#+', weight: 6),
        FrameBenchmark::ProfileSample.new(component: 'bus', code: 'Bus#read', weight: 1),
        FrameBenchmark::ProfileSample.new(component: 'around the emulator', code: 'Array#each', weight: 5)
      )
    end
  end
end
