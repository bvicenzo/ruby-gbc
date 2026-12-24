# frozen_string_literal: true

require 'ruby/gbc/frontends/frame_rate'

RSpec.describe Ruby::Gbc::Frontends::FrameRate do
  describe '#to_s' do
    subject(:frame_rate) { described_class.new(clock:) }

    let(:clock) { -> { times.shift } }

    context 'when a second has not passed yet' do
      let(:times) { [10.0, 10.99] }

      before { frame_rate.tick }

      it('says that there is no number yet') { expect(frame_rate.to_s).to eq('-- fps') }
    end

    context 'when a second has just passed' do
      let(:times) { [10.0, 10.5, 11.0] }

      before { 2.times { frame_rate.tick } }

      it('is of the frames of that second') { expect(frame_rate.to_s).to eq('2.0 fps') }
    end

    context 'when the last frame ends some time after the second' do
      let(:times) { [10.0, 10.5, 11.25] }

      before { 2.times { frame_rate.tick } }

      it('divides by all of that time') { expect(frame_rate.to_s).to eq('1.6 fps') }
    end

    context 'when the next second is still going on' do
      let(:times) { [10.0, 10.5, 11.0, 11.1, 11.2] }

      before { 4.times { frame_rate.tick } }

      it('keeps the number of the last one') { expect(frame_rate.to_s).to eq('2.0 fps') }
    end

    context 'when the next second ends' do
      let(:times) { [10.0, 10.5, 11.0, 12.0] }

      before { 3.times { frame_rate.tick } }

      it('counts only its own frames') { expect(frame_rate.to_s).to eq('1.0 fps') }
    end
  end
end
