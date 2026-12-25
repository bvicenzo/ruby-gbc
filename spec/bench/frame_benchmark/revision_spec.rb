# frozen_string_literal: true

require 'open3'

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::Revision do
  describe '.checked_out' do
    context 'when git does not know the commit' do
      it 'raises an error with the words of git' do
        expect { |block| described_class.checked_out('no-such-commit', &block) }
          .to raise_error(BenchmarkTools::Error, /no-such-commit/)
      end
    end

    context 'when git knows the commit' do
      let(:repository) { described_class::REPOSITORY }

      it 'gives a copy of its code', :aggregate_failures do
        described_class.checked_out('HEAD') do |revision|
          expect(revision.name).to eq('before')
          expect(File).to exist(File.join(revision.root, 'lib/ruby/gbc.rb'))
        end
      end

      it 'takes the copy away, even if something fails' do
        catch(:failure) { described_class.checked_out('HEAD') { throw :failure } }

        expect(Open3.capture2('git', '-C', repository, 'worktree', 'list').first).not_to include('ruby-gbc-')
      end
    end
  end
end
