# frozen_string_literal: true

require 'ruby/gbc/saves'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Saves::BatteryKeeper do
  describe '.open' do
    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    before { File.binwrite('game.sav', [7, *[0] * 8191].pack('C*')) }

    context 'when the cartridge has no clock' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.counting_in_its_ram) }
      let(:console) { Ruby::Gbc::Console.new(cartridge:) }

      it 'gives the console what the file has' do
        described_class.open(console, path: 'game.sav', messages: StringIO.new, time: Ruby::Gbc::Saves::NoTimeOfDay)

        expect(console.battery_ram.first).to eq(7)
      end
    end

    context 'when the cartridge has a clock' do
      let(:cartridge) do
        Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x10, ram_size: 0x02))
      end
      let(:console) { Ruby::Gbc::Console.new(cartridge:) }

      it 'keeps the clock in the file too, after the RAM' do
        keeper =
          described_class.open(console, path: 'game.sav', messages: StringIO.new, time: Ruby::Gbc::Saves::NoTimeOfDay)
        keeper.finish

        expect(File.size('game.sav')).to eq(8192 + 48)
      end
    end
  end

  describe '#frame_ended' do
    subject(:keeper) { described_class.new(console:, file:, messages:) }

    let(:console) { instance_double(Ruby::Gbc::Console, 'battery_ram=': nil) }
    let(:file) do
      instance_double(Ruby::Gbc::Saves::BatteryFile, path: 'game.sav', read: [0], write: nil, ensure_writable: nil)
    end
    let(:messages) { StringIO.new }

    context 'when the cartridge has a clock, and the computer counted more time than the game' do
      let(:clock_record) { instance_double(Ruby::Gbc::Saves::ClockRecord, times_set: 0, catch_up: nil) }

      before { allow(console).to receive(:battery_ram).and_return([0]) }

      it 'has the clock catch up, without waiting for the next look at the RAM', :aggregate_failures do
        described_class.new(console:, file:, messages:, clock_record:).frame_ended

        expect(clock_record).to have_received(:catch_up).once
        expect(file).not_to have_received(:write)
      end
    end

    context 'when a second has not passed' do
      before { allow(console).to receive(:battery_ram).and_return([0], [1]) }

      it 'writes nothing' do
        59.times { keeper.frame_ended }

        expect(file).not_to have_received(:write)
      end
    end

    context 'when the RAM is as it was loaded' do
      before do
        allow(console).to receive(:battery_ram).and_return([9], [0])
        keeper.load
      end

      it 'writes nothing' do
        120.times { keeper.frame_ended }

        expect(file).not_to have_received(:write)
      end
    end

    context 'when the game set the clock, and the RAM is as it was loaded' do
      let(:clock_record) { instance_double(Ruby::Gbc::Saves::ClockRecord, bytes: [7, 8], catch_up: nil) }

      before do
        allow(console).to receive(:battery_ram).and_return([0])
        allow(clock_record).to receive(:times_set).and_return(0, 5, 5)
      end

      it 'writes both' do
        keeper_of_both = described_class.new(console:, file:, messages:, clock_record:)
        120.times { keeper_of_both.frame_ended }

        expect(file).to have_received(:write).with([0, 7, 8])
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

      # Such as when the game counts something there all the time.
      context 'and it never stops changing' do
        before { allow(console).to receive(:battery_ram).and_return([0], *(1..20).map { |count| [count] }) }

        it 'writes it all the same after 10 seconds, and then after 10 more', :aggregate_failures do
          599.times { keeper.frame_ended }
          expect(file).not_to have_received(:write)
          601.times { keeper.frame_ended }
          expect(file).to have_received(:write).twice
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

      context 'and the cartridge has a clock' do
        let(:clock_record) { instance_double(Ruby::Gbc::Saves::ClockRecord, bytes: [7, 8], times_set: 0, catch_up: nil) }

        before { allow(console).to receive(:battery_ram).and_return([0], [1], [1]) }

        it 'writes the clock after the RAM' do
          keeper_of_both = described_class.new(console:, file:, messages:, clock_record:)
          120.times { keeper_of_both.frame_ended }

          expect(file).to have_received(:write).with([1, 7, 8])
        end
      end

      context 'and it cannot be written' do
        before do
          allow(console).to receive(:battery_ram).and_return([0], [1])
          allow(file).to receive(:write).and_raise(Errno::ENOSPC)
        end

        it 'says so, once, and the game goes on', :aggregate_failures do
          expect { 240.times { keeper.frame_ended } }.not_to raise_error
          expect(messages.string).to eq("the game could not be saved in game.sav: No space left on device\n")
          expect(file).to have_received(:write).exactly(3).times
        end
      end

      context 'and it can be written only now and then' do
        before do
          allow(console).to receive(:battery_ram).and_return([0], [1], [1], [1], [2], [2])
          answers = [-> { raise Errno::ENOSPC }, -> {}, -> { raise Errno::ENOSPC }].each
          allow(file).to receive(:write) { answers.next.call }
        end

        it 'says so each time that it stops working' do
          300.times { keeper.frame_ended }

          expect(messages.string.lines.size).to eq(2)
        end
      end
    end
  end

  describe '#finish' do
    subject(:keeper) { described_class.new(console:, file:, messages: StringIO.new) }

    let(:console) { instance_double(Ruby::Gbc::Console, 'battery_ram=': nil) }
    let(:file) do
      instance_double(Ruby::Gbc::Saves::BatteryFile, path: 'game.sav', read: [0], write: nil, ensure_writable: nil)
    end

    context 'when the RAM is as it was loaded' do
      before do
        allow(console).to receive(:battery_ram).and_return([9], [0])
        keeper.load
      end

      it 'leaves no file' do
        keeper.finish

        expect(file).not_to have_received(:write)
      end
    end

    context 'when time passed, and nothing else changed' do
      let(:keeper_of_both) { described_class.new(console:, file:, messages: StringIO.new, clock_record:) }
      let(:clock_record) do
        instance_double(
          Ruby::Gbc::Saves::ClockRecord,
          bytes: [7, 8],
          times_set: 0,
          sizes: [0, 2],
          load: nil,
          catch_up: nil
        )
      end

      before { allow(console).to receive(:battery_ram).and_return([0]) }

      context 'and no file had the clock' do
        before do
          allow(clock_record).to receive_messages(starts_now?: true, must_be_written_at_end?: false)
          keeper_of_both.load
        end

        it 'writes the RAM and the clock, so that the file says when it started' do
          keeper_of_both.finish

          expect(file).to have_received(:write).with([0, 7, 8])
        end
      end

      context 'and the file had the clock' do
        context 'and the computer counts the time too' do
          before do
            allow(clock_record).to receive_messages(starts_now?: false, must_be_written_at_end?: false)
            keeper_of_both.load
          end

          # Somebody may have played the same game in another window, or put an older save back.
          it 'leaves the file as it is now' do
            keeper_of_both.finish

            expect(file).not_to have_received(:write)
          end
        end

        context 'and nobody else counts the time' do
          before do
            allow(clock_record).to receive_messages(starts_now?: false, must_be_written_at_end?: true)
            keeper_of_both.load
          end

          it 'writes the RAM and the clock' do
            keeper_of_both.finish

            expect(file).to have_received(:write).with([0, 7, 8])
          end
        end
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
        context 'and the cartridge has no clock' do
          it 'writes it' do
            keeper.finish

            expect(file).to have_received(:write).with([1])
          end
        end

        # No frame ends while the window is paused, so the clock may be behind when it closes.
        context 'and the cartridge has a clock' do
          let(:clock_record) { instance_double(Ruby::Gbc::Saves::ClockRecord, times_set: 0, catch_up: nil, bytes: [7]) }

          it 'has the clock catch up before it writes both', :aggregate_failures do
            described_class.new(console:, file:, messages: StringIO.new, clock_record:).finish

            expect(clock_record).to have_received(:catch_up).ordered
            expect(clock_record).to have_received(:bytes).ordered
            expect(file).to have_received(:write).with([1, 7])
          end
        end
      end
    end
  end

  describe '#load' do
    subject(:keeper) { described_class.new(console:, file:, messages: StringIO.new) }

    let(:console) { instance_double(Ruby::Gbc::Console, battery_ram: [0, 0], 'battery_ram=': nil) }

    context 'when the save could not be written' do
      let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, read: nil) }

      before { allow(file).to receive(:ensure_writable).and_raise(Errno::EACCES) }

      it('raises what the system says') { expect { keeper.load }.to raise_error(Errno::EACCES) }
    end

    context 'when there is no save' do
      let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, read: nil, ensure_writable: nil) }

      it 'leaves the RAM as it is' do
        keeper.load

        expect(console).not_to have_received(:battery_ram=)
      end
    end

    context 'when there is a save' do
      let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, ensure_writable: nil) }

      context 'and the cartridge has no clock' do
        before { allow(file).to receive(:read).with(size: 2, clock_sizes: [0]).and_return([1, 2]) }

        it 'gives it to the console' do
          keeper.load

          expect(console).to have_received(:battery_ram=).with([1, 2])
        end
      end

      context 'and the cartridge has a clock' do
        let(:clock_record) { instance_double(Ruby::Gbc::Saves::ClockRecord, sizes: [0, 3], load: nil, times_set: 0, starts_now?: false) }

        before { allow(file).to receive(:read).with(size: 2, clock_sizes: [0, 3]).and_return([1, 2, 7, 8, 9]) }

        it 'gives the RAM to the console, and what comes after it to the clock', :aggregate_failures do
          described_class.new(console:, file:, messages: StringIO.new, clock_record:).load

          expect(console).to have_received(:battery_ram=).with([1, 2])
          expect(clock_record).to have_received(:load).with([7, 8, 9])
        end
      end
    end
  end

  describe '#catch_up' do
    subject(:keeper) { described_class.new(console:, file: nil, messages: StringIO.new, clock_record:) }

    let(:console) { instance_double(Ruby::Gbc::Console, battery_ram: [1]) }
    let(:clock_record) { instance_double(Ruby::Gbc::Saves::ClockRecord, times_set: 0, catch_up: nil) }

    it 'puts the clock at the time that it should show' do
      keeper.catch_up

      expect(clock_record).to have_received(:catch_up).once
    end
  end

  # The RAM and the times that the clock was set are the same as before, as may happen by chance.
  describe '#went_back' do
    subject(:keeper) { described_class.new(console:, file:, messages: StringIO.new, clock_record:) }

    let(:console) { instance_double(Ruby::Gbc::Console, battery_ram: [1], real_time_clock: clock) }
    let(:file) { instance_double(Ruby::Gbc::Saves::BatteryFile, write: nil) }
    let(:clock) { instance_double(Ruby::Gbc::Mappers::RealTimeClock) }
    let(:clock_record) do
      instance_double(Ruby::Gbc::Saves::ClockRecord, times_set: 0, went_back: nil, catch_up: nil, bytes: [7])
    end

    it 'gives the clock of the state to who keeps it, and writes the file at the end', :aggregate_failures do
      keeper.went_back(1_800_000_000)
      keeper.finish

      expect(clock_record).to have_received(:went_back).with(clock, 1_800_000_000)
      expect(file).to have_received(:write).with([1, 7])
    end
  end
end
