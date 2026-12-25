# frozen_string_literal: true

require 'tmpdir'

require_relative '../../bench/frame_benchmark'

RSpec.describe FrameBenchmark do
  describe '.load_emulator' do
    context 'when the code is from before there was a driver' do
      it 'raises an error that says so' do
        Dir.mktmpdir do |root|
          expect { described_class.load_emulator(root) }
            .to raise_error(BenchmarkTools::Error, /this code cannot play a game: .*#{root}/)
        end
      end
    end

    context 'when the code can play a game' do
      it { expect { described_class.load_emulator(described_class::Revision::REPOSITORY) }.not_to raise_error }
    end
  end
end
