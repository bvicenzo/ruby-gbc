# frozen_string_literal: true

require 'ruby/gbc/saves'
require 'stringio'

RSpec.describe Ruby::Gbc::Saves::BatteryKeeper do
  describe '#frame_ended' do
    subject(:keeper) { described_class.new(console:, file:, messages:) }

    let(:console) { instance_double(Ruby::Gbc::Console) }
    let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, read: nil, write: nil) }
    let(:messages) { StringIO.new }

    context 'when a second has not passed' do
      before { allow(console).to receive(:battery_ram).and_return([0], [1]) }

      it 'writes nothing' do
        59.times { keeper.frame_ended }

        expect(file).not_to have_received(:write)
      end
    end

    context 'when the RAM is as it was loaded' do
      before { allow(console).to receive(:battery_ram).and_return([0]) }

      it 'writes nothing' do
        120.times { keeper.frame_ended }

        expect(file).not_to have_received(:write)
      end
    end

    context 'when the RAM changed' do
      context 'but it is still changing a second later' do
        before { allow(console).to receive(:battery_ram).and_return([0], [1], [2]) }

        it 'waits, because the game may be in the middle of a save' do
          120.times { keeper.frame_ended }

          expect(file).not_to have_received(:write)
        end
      end

      context 'and it is the same a second later' do
        before { allow(console).to receive(:battery_ram).and_return([0], [1], [1], [1]) }

        it 'writes it once', :aggregate_failures do
          180.times { keeper.frame_ended }

          expect(file).to have_received(:write).once
          expect(file).to have_received(:write).with([1])
        end
      end

      context 'and it cannot be written' do
        before do
          allow(console).to receive(:battery_ram).and_return([0], [1])
          allow(file).to receive(:write).and_raise(Errno::ENOSPC)
        end

        it 'says so, once, and the game goes on', :aggregate_failures do
          expect { 240.times { keeper.frame_ended } }.not_to raise_error
          expect(messages.string).to eq("the game could not be saved: No space left on device\n")
          expect(file).to have_received(:write).exactly(3).times
        end
      end
    end
  end

  describe '#finish' do
    subject(:keeper) { described_class.new(console:, file:, messages: StringIO.new) }

    let(:console) { instance_double(Ruby::Gbc::Console) }
    let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, read: nil, write: nil) }

    context 'when the RAM is as it was loaded' do
      before { allow(console).to receive(:battery_ram).and_return([0]) }

      it 'leaves no file' do
        keeper.finish

        expect(file).not_to have_received(:write)
      end
    end

    context 'when the RAM is as it was last written' do
      before { allow(console).to receive(:battery_ram).and_return([0], [1], [1], [1]) }

      it 'does not write it again' do
        120.times { keeper.frame_ended }
        keeper.finish

        expect(file).to have_received(:write).once
      end
    end

    context 'when the RAM changed' do
      before { allow(console).to receive(:battery_ram).and_return([0], [1]) }

      context 'but it cannot be written' do
        before { allow(file).to receive(:write).and_raise(Errno::ENOSPC) }

        it('raises what the system says') { expect { keeper.finish }.to raise_error(Errno::ENOSPC) }
      end

      context 'and it can be written' do
        it 'writes it' do
          keeper.finish

          expect(file).to have_received(:write).with([1])
        end
      end
    end
  end

  describe '#load' do
    subject(:keeper) { described_class.new(console:, file:, messages: StringIO.new) }

    let(:console) { instance_double(Ruby::Gbc::Console, battery_ram: [0, 0], 'battery_ram=': nil) }

    context 'when there is no save' do
      let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, read: nil) }

      it 'leaves the RAM as it is' do
        keeper.load

        expect(console).not_to have_received(:battery_ram=)
      end
    end

    context 'when there is a save' do
      let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile) }

      before { allow(file).to receive(:read).with(size: 2).and_return([1, 2]) }

      it 'gives it to the console' do
        keeper.load

        expect(console).to have_received(:battery_ram=).with([1, 2])
      end
    end
  end
end
