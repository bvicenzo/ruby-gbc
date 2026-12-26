# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::Cursor do
  describe '#move' do
    context 'when the list fits' do
      subject(:cursor) { described_class.new(size: 3, rows: 6) }

      it 'stops at both ends, and all is seen', :aggregate_failures do
        cursor.move(-1)
        expect(cursor.focus).to eq(0)

        cursor.move(9)
        expect(cursor).to have_attributes(focus: 2, seen: 0...3)
        expect(cursor).not_to be_more_above
        expect(cursor).not_to be_more_below
      end
    end

    context 'when the list is longer than what is seen' do
      subject(:cursor) { described_class.new(size: 5, rows: 3) }

      it 'moves the list only as much as it has to', :aggregate_failures do
        cursor.move(2)
        expect(cursor.seen).to eq(0...3)

        cursor.move(1)
        expect(cursor.seen).to eq(1...4)

        cursor.move(-2)
        expect(cursor.seen).to eq(1...4)

        cursor.move(-1)
        expect(cursor.seen).to eq(0...3)
      end
    end
  end

  describe '#move_pages' do
    subject(:cursor) { described_class.new(size: 8, rows: 3, focus: 1) }

    it 'moves by what is seen' do
      expect([1, 1, 1, -1].map { |pages| cursor.move_pages(pages) && cursor.focus }).to eq([4, 7, 7, 4])
    end
  end

  describe '#more_above?' do
    context 'when the cursor starts at the last line' do
      subject(:cursor) { described_class.new(size: 5, rows: 3, focus: 4) }

      it 'is so, and nothing is below', :aggregate_failures do
        expect(cursor).to be_more_above
        expect(cursor).not_to be_more_below
      end
    end
  end

  describe '#more_below?' do
    context 'when the cursor starts at the first line' do
      subject(:cursor) { described_class.new(size: 5, rows: 3) }

      it 'is so, and nothing is above', :aggregate_failures do
        expect(cursor).to be_more_below
        expect(cursor).not_to be_more_above
      end
    end
  end
end
