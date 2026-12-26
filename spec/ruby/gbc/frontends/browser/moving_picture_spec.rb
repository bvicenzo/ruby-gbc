# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::MovingPicture do
  describe '#look_at' do
    subject(:moving_picture) { described_class.new }

    context 'when a second has 29 different pictures, however often they change' do
      it 'has not found it' do
        60.times { |frame| moving_picture.look_at([frame % 29]) }

        expect(moving_picture).not_to be_found
      end
    end

    context 'when a second has 30 different pictures' do
      it 'has found it, when that second ends', :aggregate_failures do
        59.times { |frame| moving_picture.look_at([frame % 30]) }
        expect(moving_picture).not_to be_found

        moving_picture.look_at([0])
        expect(moving_picture).to be_found
      end
    end

    context 'when the 30 pictures are of two seconds' do
      it 'has not found it' do
        120.times { |frame| moving_picture.look_at([frame / 4]) }

        expect(moving_picture).not_to be_found
      end
    end

    context 'when nothing moves for a minute' do
      it 'takes what there is', :aggregate_failures do
        3599.times { moving_picture.look_at([0]) }
        expect(moving_picture).not_to be_found

        moving_picture.look_at([0])
        expect(moving_picture).to be_found
      end
    end
  end
end
