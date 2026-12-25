# frozen_string_literal: true

require_relative '../../../bench/benchmark_tools'

RSpec.describe BenchmarkTools::Machine do
  describe '#description' do
    context 'when the system tells everything' do
      subject(:machine) do
        described_class.new(
          processors: "processor : 0\nmodel name\t: Fast CPU @ 3 GHz\nprocessor : 1\nmodel name\t: Fast CPU @ 3 GHz\n",
          load_average: "0.52 0.60 0.70 1/900 1234\n",
          power_profile: "performance\n"
        )
      end

      it 'has the Ruby, the processor, the power profile and the load' do
        expect(machine.description)
          .to eq("#{RUBY_DESCRIPTION}; Fast CPU @ 3 GHz; power profile performance; load 0.52 at the start")
      end
    end

    context 'when the system tells nothing' do
      subject(:machine) { described_class.new(processors: '', load_average: '', power_profile: '') }

      it 'says what is not known' do
        expect(machine.description)
          .to eq("#{RUBY_DESCRIPTION}; processor unknown; power profile unknown; load unknown at the start")
      end
    end
  end

  describe '.current' do
    context 'when the system has none of the sources' do
      before do
        allow(File).to receive(:exist?).and_return(false)
        allow(Open3).to receive(:capture2).and_raise(Errno::ENOENT)
      end

      it 'does not fail' do
        expect(described_class.current.description).to end_with('power profile unknown; load unknown at the start')
      end
    end

    context 'when the system has them' do
      before do
        allow(File).to receive_messages(exist?: true, read: '0.52 0.60')
        allow(Open3).to receive(:capture2).with('powerprofilesctl', 'get').and_return(['balanced', nil])
      end

      it 'has what they say' do
        expect(described_class.current.description).to end_with('power profile balanced; load 0.52 at the start')
      end
    end
  end
end
