# frozen_string_literal: true

require 'rake'

RSpec.describe 'rake cpu:doctor', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['cpu:doctor'] }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/cpu_doctor.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    context 'when the logs were not fetched' do
      before { allow(TestRoms::LogComparison).to receive(:of).with(6).and_raise(Errno::ENOENT) }

      it 'fails, saying how to fetch them' do
        expect { task.invoke('6') }.to fail_the_task.and output(/rake test_roms:fetch/).to_stderr
      end
    end

    context 'when there is no log with the number' do
      before { allow(TestRoms::LogComparison).to receive(:of).with(0).and_raise(ArgumentError, 'there is no log 0') }

      it('fails, saying so') { expect { task.invoke }.to fail_the_task.and output("there is no log 0\n").to_stderr }
    end

    context 'when a line of the log differs' do
      let(:comparison) { instance_double(TestRoms::LogComparison, result:) }
      let(:result) { TestRoms::LogComparison::Result.new(lines: 7, expected: 'A:01', actual: 'A:02') }

      before { allow(TestRoms::LogComparison).to receive(:of).with(2).and_return(comparison) }

      it 'fails, with both lines' do
        show_both_lines = output("The next one does not.\nThe log: A:01\nOurs:    A:02\n").to_stderr

        expect { task.invoke('2') }.to fail_the_task.and(show_both_lines).and output("7 lines match\n").to_stdout
      end
    end

    context 'when the whole log agrees' do
      let(:comparison) { instance_double(TestRoms::LogComparison, result:) }
      let(:result) { TestRoms::LogComparison::Result.new(lines: 7, expected: nil, actual: nil) }

      before { allow(TestRoms::LogComparison).to receive(:of).with(6).and_return(comparison) }

      it('says so') { expect { task.invoke('6') }.to output("7 lines match\nAll lines match\n").to_stdout }
    end
  end
end
