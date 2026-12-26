# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::StatePictures do
  describe '#picture_of' do
    subject(:pictures) { described_class.new(format:, files:, new_console:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:format) { Ruby::Gbc::Saves::StateFormat.new(cartridge:, model: Ruby::Gbc::Dmg) }
    let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles) }
    let(:new_console) { -> { Ruby::Gbc::Console.new(cartridge:) } }

    context 'when the slot is empty' do
      before { allow(files).to receive(:read).with(3).and_return(nil) }

      it { expect(pictures.picture_of(3)).to be_nil }
    end

    context 'when the slot has something that is not a state' do
      before { allow(files).to receive(:read).with(3).and_return('a photo') }

      it { expect(pictures.picture_of(3)).to be_nil }
    end

    context 'when the file cannot be read' do
      before { allow(files).to receive(:read).and_raise(Errno::EACCES) }

      it { expect(pictures.picture_of(3)).to be_nil }
    end

    context 'when two slots have a state' do
      let(:played) { Ruby::Gbc::Console.new(cartridge:) }
      let(:states) do
        [0x1234, 0x0F0F].map do |colour|
          played.frame_buffer.fill(colour)
          format.encode(played, saved_at: 0)
        end
      end

      before { allow(files).to receive(:read) { |slot| states.fetch(slot) } }

      it 'has the picture that each was saved with, and the second does not change the first', :aggregate_failures do
        first = pictures.picture_of(0)

        expect(pictures.picture_of(1).uniq).to eq([0x0F0F])
        expect(first.uniq).to eq([0x1234])
      end
    end
  end
end
