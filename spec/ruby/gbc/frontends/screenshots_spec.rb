# frozen_string_literal: true

require 'chunky_png'
require 'tmpdir'
require 'ruby/gbc/frontends/screenshots'

RSpec.describe Ruby::Gbc::Frontends::Screenshots do
  describe '.new' do
    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when nobody says which folder' do
      it 'is the current one' do
        path = described_class.new(name: 'red').save(Array.new(23_040, 0))

        expect(File.dirname(path)).to eq(Dir.pwd)
      end
    end
  end

  describe '#save' do
    subject(:screenshots) { described_class.new(name: 'red', directory:, clock:) }

    let(:clock) { -> { Time.new(2026, 12, 24, 20, 5, 9.25r) } }
    let(:frame_buffer) { Array.new(23_040, 0x7FFF) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when the folder cannot be written' do
      let(:directory) { 'nothing' }

      it('raises what Ruby says') { expect { screenshots.save(frame_buffer) }.to raise_error(Errno::ENOENT) }
    end

    context 'when the folder can be written' do
      let(:directory) { '.' }

      it 'writes a file with the name of the game and the time, and gives its path', :aggregate_failures do
        path = screenshots.save(frame_buffer)

        expect(path).to eq(File.join(directory, 'red-20261224-200509-250.png'))
        expect(ChunkyPNG::Image.from_file(path).pixels.uniq).to eq([ChunkyPNG::Color::WHITE])
      end
    end
  end
end
