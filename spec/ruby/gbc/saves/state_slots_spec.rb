# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::StateSlots do
  describe '#save' do
    subject(:slots) { described_class.new(console:, format:, files:, battery_keeper:) }

    let(:battery_keeper) { instance_double(Ruby::Gbc::Saves::BatteryKeeper, catch_up: nil) }
    let(:format) { instance_double(Ruby::Gbc::Saves::StateFormat, encode: 'state') }
    let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: nil, write: nil) }

    context 'when the boot ROM still runs' do
      let(:console) { instance_double(Ruby::Gbc::Console, booting?: true) }

      it 'says so, and saves nothing', :aggregate_failures do
        expect(slots.save).to eq('the game did not start yet')
        expect(files).not_to have_received(:write)
      end
    end

    context 'when the game started' do
      let(:console) { instance_double(Ruby::Gbc::Console, booting?: false) }

      context 'but the file cannot be written' do
        before { allow(files).to receive(:write).and_raise(Errno::ENOSPC, '/a/long/path') }

        it('says why') { expect(slots.save).to eq('slot 0: No space left on device') }
      end

      context 'and the file can be written' do
        before { allow(Time).to receive(:now).and_return(Time.at(1_800_000_000)) }

        # The window may be paused, and then no frame gives the clock of the cartridge the time that passes.
        it 'puts the clock right, and writes the state, with the time, in the slot', :aggregate_failures do
          expect(slots.save).to eq('slot 0: saved')
          expect(battery_keeper).to have_received(:catch_up).ordered
          expect(format).to have_received(:encode).with(console, saved_at: 1_800_000_000).ordered
          expect(files).to have_received(:write).with(0, 'state')
        end
      end
    end
  end

  describe '#load' do
    subject(:slots) { described_class.new(console:, format:, files:, battery_keeper:) }

    let(:console) { instance_double(Ruby::Gbc::Console) }
    let(:format) { instance_double(Ruby::Gbc::Saves::StateFormat) }
    let(:battery_keeper) { instance_double(Ruby::Gbc::Saves::BatteryKeeper, went_back: nil) }

    context 'when the slot is empty' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: nil, read: nil) }

      it('says so') { expect(slots.load).to eq('slot 0: empty') }
    end

    context 'when the file cannot be read' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: 2) }

      before { allow(files).to receive(:read).and_raise(Errno::EACCES, '/a/long/path') }

      it('says why') { expect(slots.load).to eq('slot 2: Permission denied') }
    end

    context 'when the slot has a state' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: 2, read: 'state') }

      context 'but the game cannot go back to it' do
        before { allow(format).to receive(:restore).and_raise(Ruby::Gbc::Saves::InvalidState, 'of the Color') }

        it 'says why, and the battery goes on as it was', :aggregate_failures do
          expect(slots.load).to eq('slot 2: of the Color')
          expect(battery_keeper).not_to have_received(:went_back)
        end
      end

      context 'and the game can go back to it' do
        before { allow(format).to receive(:restore).with(console, 'state').and_return(1_800_000_000) }

        it 'does so, and tells the battery since when', :aggregate_failures do
          expect(slots.load).to eq('slot 2: loaded')
          expect(battery_keeper).to have_received(:went_back).with(1_800_000_000)
        end
      end
    end
  end

  describe '#choose_next' do
    subject(:slots) { described_class.new(console: nil, format: nil, files:, battery_keeper: nil) }

    context 'when it is not in the last slot' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: 8) }

      it('goes to the one after') { expect(slots.choose_next).to eq('slot 9') }
    end

    context 'when it is in the last slot' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: 9) }

      it('goes to the first') { expect(slots.choose_next).to eq('slot 0') }
    end
  end

  describe '#choose_previous' do
    subject(:slots) { described_class.new(console: nil, format: nil, files:, battery_keeper: nil) }

    context 'when it is in the first slot' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: nil) }

      it('goes to the last') { expect(slots.choose_previous).to eq('slot 9') }
    end

    context 'when it is not in the first slot' do
      let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: 8) }

      it('goes to the one before') { expect(slots.choose_previous).to eq('slot 7') }
    end
  end

  describe '#choose' do
    subject(:slots) { described_class.new(console: nil, format: nil, files:, battery_keeper: nil) }

    let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: nil) }

    it 'says the slot, which is the current one from then on', :aggregate_failures do
      expect(slots.choose(4)).to eq('slot 4')
      expect(slots.current).to eq(4)
    end
  end

  describe '#all' do
    subject(:slots) { described_class.new(console: nil, format: nil, files:, battery_keeper: nil) }

    let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: nil) }

    it('has ten') { expect(slots.all).to eq([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) }
  end

  describe '#written' do
    subject(:slots) { described_class.new(console: nil, format: nil, files:, battery_keeper: nil) }

    let(:files) { instance_double(Ruby::Gbc::Saves::StateFiles, last_written: nil, written: [3]) }

    it('is what the files say') { expect(slots.written).to eq([3]) }
  end
end
