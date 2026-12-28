# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/spinel_benchmark'
require_relative '../../support/tiny_spinel'

RSpec.describe SpinelBenchmark::CompiledProcess do
  describe '#prepare' do
    subject(:process) { described_class.new('spinel/frames.rb', compiler:) }

    let(:compiler) { instance_double(SpinelBenchmark::Compiler, executable: 'frames-spinel') }

    it 'has the executable made, and runs nothing', :aggregate_failures do
      expect { process.prepare('spinel') }.not_to raise_error
      expect(compiler).to have_received(:executable).with('spinel/frames.rb', 'spinel')
    end
  end

  describe '#last_line' do
    subject(:process) { described_class.new('spinel/frames.rb', compiler:) }

    let(:directory) { Dir.mktmpdir }
    let(:executable) { File.join(directory, 'frames-spinel') }
    let(:compiler) { instance_double(SpinelBenchmark::Compiler) }

    before { allow(compiler).to receive(:executable).with('spinel/frames.rb', 'spinel').and_return(executable) }

    after { FileUtils.remove_entry(directory) }

    context 'when the executable fails' do
      before { TinySpinel.install(executable, "#!/bin/sh\nexit 1\n") }

      it 'raises FailedRun, with what was asked for' do
        expect { process.last_line('spinel', 'fairylake', 'now') }
          .to raise_error(BenchmarkTools::FailedRun, 'the benchmark failed: frames-spinel spinel fairylake now')
      end
    end

    context 'when the executable does its work' do
      before { TinySpinel.install(executable, "#!/bin/sh\necho something else\necho \"$@\"\n") }

      it 'gives its last line' do
        expect(process.last_line('spinel', 'fairylake', 'now')).to eq("spinel fairylake now\n")
      end
    end
  end
end
