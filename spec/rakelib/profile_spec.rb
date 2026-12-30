# frozen_string_literal: true

require 'rake'

require_relative '../../bench/frame_benchmark'

RSpec.describe 'rake profile:frames', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['profile:frames'] }

    let(:process) { instance_double(BenchmarkTools::RubyProcess) }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/profile.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    before { allow(BenchmarkTools::RubyProcess).to receive(:new).with(%r{/bench/profile\.rb\z}).and_return(process) }

    context 'when there is no workload with the name' do
      before { stub_const('ENV', { 'WORKLOADS' => 'tetris' }) }

      it 'fails with one sentence' do
        expect { task.invoke }.to fail_the_task.and output(/\Athere is no workload "tetris"; .*\n\z/).to_stderr
      end
    end

    context 'when there are workloads to play' do
      before do
        stub_const('ENV', { 'WORKLOADS' => 'fairylake,pokemon-red' })
        allow(File).to receive(:file?).and_return(true)
        allow(process).to receive(:last_line).and_return('[{"component":"bus","code":"Bus#read","weight":3}]')
      end

      it 'says where the time of each goes, under the JIT that a game plays with', :aggregate_failures do
        expect { task.invoke }
          .to output(/goes: fairylake$.*; zjit$.*Bus#read.*goes: pokemon-red$.*Bus#read/m).to_stdout
        expect(process).to have_received(:last_line).with('zjit', 'fairylake')
      end
    end
  end
end
