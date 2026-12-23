# frozen_string_literal: true

RSpec.describe AllocationFreeCode do
  describe '#allocate_nothing' do
    context 'when the code creates an object at every call' do
      it('does not match') { expect { Object.new }.not_to allocate_nothing }
    end

    context 'when the code creates an object only at the first call' do
      let(:memory) { {} }

      it('matches') { expect { memory[:object] ||= Object.new }.to allocate_nothing }
    end

    context 'when the code creates no object' do
      it('matches') { expect { 1 + 1 }.to allocate_nothing }
    end
  end

  describe AllocationFreeCode::Matcher do
    describe '#failure_message' do
      subject(:matcher) { described_class.new }

      before { matcher.matches?(-> { [Object.new, Object.new] }) }

      it { expect(matcher.failure_message).to eq('expected the code to create no object, but each call creates 3') }
    end
  end
end
