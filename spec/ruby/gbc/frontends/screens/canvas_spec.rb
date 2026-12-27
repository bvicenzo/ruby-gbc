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
      expect(picture).to eq([5] * 92_160)
    end
  end

  describe '#write' do
    subject(:canvas) { described_class.new(background: 0) }

    context 'when the text fits' do
      it 'is in its cells' do
        canvas.write('-', column: 2, row: 1, colour: 1)

        expect(canvas.frame_buffer.each_index.select { |pixel| canvas.frame_buffer[pixel] == 1 })
          .to eq(Array.new(5) { |column| ((8 + 3) * 320) + 16 + 1 + column })
      end
    end

    context 'when the text is longer than the row' do
      it 'does not go on in the next row' do
        canvas.write('---', column: 38, row: 0, colour: 1)

        expect(canvas.frame_buffer.count(1)).to eq(10)
      end
    end
  end

  describe '#surround' do
    subject(:canvas) { described_class.new(background: 0) }

    it 'draws a line just outside the area' do
      canvas.surround(left: 2, top: 1, width: 2, height: 1, colour: 1)

      expect(canvas.frame_buffer.each_slice(320).first(4).map { |row| row.first(6) })
        .to eq([[0, 1, 1, 1, 1, 0], [0, 1, 0, 0, 1, 0], [0, 1, 1, 1, 1, 0], [0, 0, 0, 0, 0, 0]])
    end
  end

  describe '#write_centred' do
    subject(:canvas) { described_class.new }

    context 'when no columns are given' do
      it 'is in the middle of the row' do
        canvas.write_centred('ABCD', row: 2)

        expect(WrittenText.rows_of(canvas.frame_buffer)).to include(2 => "#{' ' * 18}ABCD")
      end
    end

    context 'when the text leaves an odd number of columns' do
      it 'has the odd one on its right' do
        canvas.write_centred('ABC', row: 2, columns: 10...20)

        expect(WrittenText.rows_of(canvas.frame_buffer)).to include(2 => "#{' ' * 13}ABC")
      end
    end

    context 'when the text is longer than the columns' do
      it 'has only its start' do
        canvas.write_centred('ABCDEF', row: 2, columns: 10...14)

        expect(WrittenText.rows_of(canvas.frame_buffer)).to include(2 => "#{' ' * 10}ABCD")
      end
    end
  end

  describe '#draw' do
    subject(:canvas) { described_class.new(background: 0) }

    let(:picture) { Array.new(23_040) { |pixel| pixel + 1 } }

    it 'has the picture of the console, pixel by pixel', :aggregate_failures do
      canvas.draw(picture, left: 80, top: 8)
      rows = canvas.frame_buffer.each_slice(320).to_a

      expect(rows[8][79..240]).to eq([0, *1..160, 0])
      expect(rows[151][79..240]).to eq([0, *22_881..23_040, 0])
      expect(rows.values_at(7, 152)).to eq([[0] * 320] * 2)
    end
  end
end
