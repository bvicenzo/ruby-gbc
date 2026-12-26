# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::PixelFont do
  describe 'GLYPH_ROWS' do
    it 'has 7 rows of 5 pixels for each letter' do
      expect(described_class::GLYPH_ROWS.values).to all(match(Array.new(7) { match(/\A[.#]{5}\z/) }))
    end
  end

  describe '.draw' do
    let(:frame_buffer) { Array.new(160 * 144, 0) }

    context 'when every letter is here' do
      # The first letter is a column of three pixels in its middle, and the second starts 8 pixels after it.
      it 'colours the pixels of the letters, one cell after another, and nothing else' do
        described_class.draw("'-", frame_buffer, left: 16, top: 8, colour: 9)
        places = frame_buffer.each_index.select { |pixel| frame_buffer[pixel] == 9 }

        expect(places.map { |pixel| pixel.divmod(160) })
          .to eq([[8, 19], [9, 19], [10, 18], [11, 25], [11, 26], [11, 27], [11, 28], [11, 29]])
      end
    end

    context 'when a letter is not here' do
      it { expect { described_class.draw('é', frame_buffer, left: 0, top: 0, colour: 9) }.to raise_error(KeyError) }
    end
  end

  describe '.printable' do
    context 'when the text has small letters and accents' do
      it { expect(described_class.printable('Pokémon: edição 1')).to eq('POKEMON: EDICAO 1') }
    end

    context 'when the text has letters that are not here' do
      it('has a question mark for each') { expect(described_class.printable("ゼルダ\n1")).to eq('????1') }
    end

    context 'when the text has bytes that are not text' do
      it { expect(described_class.printable("a\xFFb")).to eq('A?B') }
    end
  end
end
