# frozen_string_literal: true

require 'rake'

require_relative '../../bench/spinel_benchmark'
require_relative '../support/tiny_spinel'

RSpec.describe 'rake spinel', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['spinel:fetch'] }

    let(:release) { instance_double(SpinelBenchmark::Release) }

    before { allow(SpinelBenchmark::Release).to receive(:new).and_return(release) }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/spinel.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    context 'when Spinel cannot be built' do
      before { allow(release).to receive(:build).and_raise(BenchmarkTools::Error, 'make failed') }

      it 'fails with the reason, after it said that this takes a while' do
        expect { task.invoke }
          .to fail_the_task.and output("make failed\n").to_stderr.and output(/takes some minutes, once$/).to_stdout
      end
    end

    context 'when Spinel is built' do
      let(:directory) { Dir.mktmpdir }
      let(:compiler) { File.join(directory, 'spinel') }

      before do
        TinySpinel.install(compiler, "#!/bin/sh\necho \"spinel 1.2.3 $1\"\n")
        allow(release).to receive(:build).and_return(compiler)
      end

      after { FileUtils.remove_entry(directory) }

      it('ends with its version') { expect { task.invoke }.to output(/^spinel 1\.2\.3 --version\n\z/).to_stdout }
    end
  end
end
