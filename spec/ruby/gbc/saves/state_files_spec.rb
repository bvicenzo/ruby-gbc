# frozen_string_literal: true

require 'ruby/gbc/saves'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Saves::StateFiles do
  describe '#read' do
    subject(:files) { described_class.new(directory:, rom_path: 'roms/game.gb') }

    let(:directory) { Ruby::Gbc::Saves::Directory.new({ 'XDG_DATA_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when the slot is empty' do
      it { expect(files.read(3)).to be_nil }
    end

    context 'when something was written in the slot' do
      before { files.write(3, "\x00\xFF".b) }

      it('gives it') { expect(files.read(3)).to eq("\x00\xFF".b) }
      it('leaves the others empty') { expect(files.read(2)).to be_nil }
    end
  end

  describe '#last_written' do
    subject(:files) { described_class.new(directory:, rom_path: 'roms/game.gb') }

    let(:directory) { Ruby::Gbc::Saves::Directory.new({ 'XDG_DATA_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when every slot is empty' do
      it { expect(files.last_written).to be_nil }
    end

    context 'when some have a state' do
      before do
        [9, 4, 7].each { |slot| files.write(slot, 'state') }
        File.utime(Time.at(300), Time.at(300), 'ruby-gbc/states/game/4.state')
        [7, 9].each { |slot| File.utime(Time.at(200), Time.at(200), "ruby-gbc/states/game/#{slot}.state") }
      end

      it('is that of the newest file') { expect(files.last_written).to eq(4) }
    end
  end

  describe '#written' do
    subject(:files) { described_class.new(directory:, rom_path: 'roms/game.gb') }

    let(:directory) { Ruby::Gbc::Saves::Directory.new({ 'XDG_DATA_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    it 'is the slots that have a state, in order' do
      [9, 3].each { |slot| files.write(slot, '') }

      expect(files.written).to eq([3, 9])
    end
  end
end
