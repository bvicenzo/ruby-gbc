# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::Canvas do
  describe '#clear' do
    subject(:canvas) { described_class.new(background: 5) }

    it 'has only the background, in the same Array', :aggregate_failures do
      picture = canvas.frame_buffer
      canvas.write('A', column: 0, row: 0, colour: 1)
      canvas.clear

      expect(canvas.frame_buffer).to be(picture)
      expect(picture).to eq([5] * 23_040)
    end
  end

  describe '#write' do
    subject(:canvas) { described_class.new(background: 0) }

    context 'when the text fits' do
      it 'is in its cells' do
        canvas.write('-', column: 2, row: 1, colour: 1)

        expect(canvas.frame_buffer.each_index.select { |pixel| canvas.frame_buffer[pixel] == 1 })
          .to eq(Array.new(5) { |column| ((8 + 3) * 160) + 16 + 1 + column })
      end
    end

    context 'when the text is longer than the row' do
      it 'does not go on in the next row' do
        canvas.write('---', column: 18, row: 0, colour: 1)

        expect(canvas.frame_buffer.count(1)).to eq(10)
      end
    end
  end

  describe '#surround' do
    subject(:canvas) { described_class.new(background: 0) }

    it 'draws a line just outside the area' do
      canvas.surround(left: 2, top: 1, width: 2, height: 1, colour: 1)

      expect(canvas.frame_buffer.each_slice(160).first(4).map { |row| row.first(6) })
        .to eq([[0, 1, 1, 1, 1, 0], [0, 1, 0, 0, 1, 0], [0, 1, 1, 1, 1, 0], [0, 0, 0, 0, 0, 0]])
    end
  end

  describe '#draw_half' do
    subject(:canvas) { described_class.new(background: 0) }

    let(:picture) { Array.new(23_040) { |pixel| pixel + 1 } }

    it 'has one pixel in two, of one line in two', :aggregate_failures do
      canvas.draw_half(picture, left: 8, top: 4)
      rows = canvas.frame_buffer.each_slice(160).to_a

      expect(rows[4][7..10]).to eq([0, 1, 3, 5])
      expect(rows[5][8]).to eq(321)
      expect(rows[75][87..88]).to eq([(142 * 160) + 158 + 1, 0])
      expect(rows[76]).to eq([0] * 160)
    end
  end
end
