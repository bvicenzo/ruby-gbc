# frozen_string_literal: true

require 'ruby/gbc/command_line'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine::Game do
  describe '#way_to_play' do
    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    before { File.binwrite('game.gb', RomImage.build) }

    context 'when nobody asked for a palette' do
      subject(:game) do
        described_class
          .new('game.gb', model_name: nil, palette_name: nil, boot_rom_path: false, boot_rom_folder: nil)
      end

      it('is the console') { expect(game.way_to_play).to eq('Dmg') }
    end

    context 'when somebody asked for a palette' do
      subject(:game) do
        described_class
          .new('game.gb', model_name: 'cgb', palette_name: 'left+a', boot_rom_path: false, boot_rom_folder: nil)
      end

      it('has it too') { expect(game.way_to_play).to eq('NonCgbMode-left+a') }
    end
  end
end
