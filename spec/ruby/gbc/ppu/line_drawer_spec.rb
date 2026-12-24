# frozen_string_literal: true

# What the lines look like, and how long they take, is in renderer_spec.rb, because it depends on the writes too.
RSpec.describe Ruby::Gbc::Ppu::LineDrawer do
  describe '#draw_until' do
    subject(:line_drawer) { LineDrawerBuilder.with(picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    # 8 pixels that nobody sees and 160 of the screen.
    it 'says whether the line is over, and stops there', :aggregate_failures do
      line_drawer.start(2, 1000)

      expect(line_drawer.draw_until(1000 + 167)).to be(false)
      expect(line_drawer.draw_until(5000)).to be(true)
      expect(line_drawer.next_dot).to eq(1000 + 168)
    end

    it 'draws in the line that it was given, and in no other', :aggregate_failures do
      line_drawer.start(2, 1000)
      line_drawer.draw_until(5000)

      expect(picture.drawn_frame[2 * 160, 160]).to eq((([0] * 8) + ([1] * 8) + ([2] * 8) + ([3] * 8)) * 5)
      expect(picture.drawn_frame.first(2 * 160) + picture.drawn_frame.drop(3 * 160)).to all(eq(0))
    end

    it('draws nothing before it starts') { expect(line_drawer.draw_until(5000)).to be(false) }
  end

  describe '#earliest_end' do
    subject(:line_drawer) { LineDrawerBuilder.with(picture: Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])) }

    it 'is the end of the shortest line, and stays so while nothing delays it', :aggregate_failures do
      line_drawer.start(0, 1000)

      expect(line_drawer.earliest_end).to eq(1000 + 168)
      expect { line_drawer.draw_until(1050) }.not_to change(line_drawer, :earliest_end)
    end
  end
end
