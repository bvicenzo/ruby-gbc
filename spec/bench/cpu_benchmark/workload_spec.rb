# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Workload do
  describe '.blargg' do
    context 'when the test ROMs were not fetched' do
      before { stub_const("#{described_class}::DIRECTORY", '/nowhere') }

      it 'says how to fetch them' do
        expect { described_class.blargg }.to raise_error(BenchmarkTools::Error, /not here: run .*test_roms:fetch/)
      end
    end

    context 'when the test ROMs are here' do
      let(:directory) { Dir.mktmpdir }

      before do
        stub_const("#{described_class}::DIRECTORY", directory)
        File.binwrite(File.join(directory, '02.gb'), RomImage.saying("Failed 2\n"))
        File.binwrite(File.join(directory, '01.gb'), RomImage.saying("Passed\n"))
      end

      after { FileUtils.remove_entry(directory) }

      context 'and a number of them is asked for' do
        it('has the first ones') { expect { described_class.blargg(count: 1).run }.not_to raise_error }
      end

      context 'and no number is given' do
        it 'has all of them' do
          expect { described_class.blargg.run }.to raise_error(CpuBenchmark::BrokenVariant, /Failed 2/)
        end
      end
    end
  end

  describe '#run' do
    subject(:workload) { described_class.new([cartridge, cartridge], clock:, limit_in_steps: 5_000) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.saying(text)) }
    # Each time that it is asked, two seconds have passed.
    let(:clock) { (0..).step(2).each.method(:next).to_proc }

    context 'when a ROM says that it failed' do
      let(:text) { "Failed\n" }

      it 'raises BrokenVariant, with the words of the ROM' do
        expect { workload.run }.to raise_error(CpuBenchmark::BrokenVariant, 'a test ROM did not pass: "Failed\\n"')
      end
    end

    context 'when a ROM says nothing within the limit' do
      let(:text) { 'Pas' }

      it 'raises BrokenVariant' do
        expect { workload.run }.to raise_error(CpuBenchmark::BrokenVariant, 'a test ROM did not pass: "Pas"')
      end
    end

    context 'when every ROM passes' do
      let(:text) { "Passed\n" }

      it 'adds up the time of each, and the machine cycles that it took', :aggregate_failures do
        sample = workload.run

        expect(sample.seconds).to eq(4)
        expect(sample.machine_cycles).to be > 2 * described_class::STEPS_BETWEEN_LOOKS
      end

      it 'takes the same machine cycles every time' do
        machine_cycles = Array.new(2) { workload.run.machine_cycles }

        expect(machine_cycles.uniq.size).to eq(1)
      end
    end
  end
end
