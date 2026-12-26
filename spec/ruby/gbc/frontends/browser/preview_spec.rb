# frozen_string_literal: true

require 'digest'
require 'ruby/gbc'
require 'ruby/gbc/command_line'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::Preview do
  describe '#tick' do
    subject(:preview) { described_class.new(new_game:, files:, time:) }

    let(:rom) { instance_double(Ruby::Gbc::Frontends::Browser::Rom, path: 'game.gb') }
    let(:time) { class_double(Ruby::Gbc::Saves::TimeOfDay, timestamp: 1_800_000_000) }
    let(:files) { instance_double(Ruby::Gbc::Frontends::Browser::PreviewFiles, read: nil, write: nil) }

    context 'when the game cannot be read' do
      let(:new_game) { ->(_path) { raise Errno::EACCES } }

      it 'waits until the cursor rests, and says why in few words', :aggregate_failures do
        preview.focus(rom)
        19.times { preview.tick }
        expect(preview.problem).to be_nil

        preview.tick
        expect(preview).to have_attributes(problem: 'Permission denied', frame_buffer: nil)
      end

      it 'has no problem any more when the cursor goes away' do
        preview.focus(rom)
        20.times { preview.tick }
        preview.focus(rom)

        expect(preview.problem).to be_nil
      end
    end

    context 'when the cartridge is of a kind that we do not have' do
      let(:new_game) { ->(_path) { raise Ruby::Gbc::Mappers::Unsupported, 'not yet' } }

      it 'says so' do
        preview.focus(rom)
        20.times { preview.tick }

        expect(preview.problem).to eq('not yet')
      end
    end

    context 'when the game can be played' do
      let(:new_game) { ->(_path) { game } }
      let(:game) { instance_double(Ruby::Gbc::CommandLine::Game, cartridge:, model:, console:, way_to_play: 'Dmg') }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
      let(:model) { Ruby::Gbc::Dmg }
      let(:console) { Ruby::Gbc::Console.new(cartridge:) }
      let(:moving_picture) { instance_double(Ruby::Gbc::Frontends::Browser::MovingPicture, look_at: nil) }

      before do
        allow(Ruby::Gbc::Frontends::Browser::MovingPicture).to receive(:new).and_return(moving_picture)
        allow(console).to receive(:run_frame).and_call_original
      end

      context 'and it was never seen' do
        it 'plays from the beginning, and keeps the moment when the picture moves, once', :aggregate_failures do
          allow(moving_picture).to receive(:found?).and_return(false, true)
          preview.focus(rom)
          20.times { preview.tick }
          expect(console).to have_received(:run_frame).once
          expect(files).not_to have_received(:write)

          3.times { preview.tick }
          expect(console).to have_received(:run_frame).exactly(4).times
          expect(files)
            .to have_received(:write)
            .with("#{Digest::SHA256.hexdigest(RomImage.build)}-Dmg", an_instance_of(String))
            .once
        end
      end

      context 'and its moment was kept' do
        let(:format) { Ruby::Gbc::Saves::StateFormat.new(cartridge:, model:) }

        before do
          other = Ruby::Gbc::Console.new(cartridge:)
          3.times { other.run_frame }
          allow(files).to receive(:read).with("#{format.rom_digest}-Dmg").and_return(format.encode(other, saved_at: 0))
        end

        it 'goes on from there, and looks for nothing', :aggregate_failures do
          before = console.cpu
          preview.focus(rom)
          20.times { preview.tick }

          expect(console.cpu).not_to be(before)
          expect(preview.frame_buffer).to be(console.frame_buffer)
          expect(moving_picture).not_to have_received(:look_at)
        end
      end

      context 'and the moment that was kept is of an older version' do
        before { allow(files).to receive(:read).and_return('old') }

        it 'plays from the beginning, and looks for it again' do
          allow(moving_picture).to receive(:found?).and_return(false)
          preview.focus(rom)
          20.times { preview.tick }

          expect(moving_picture).to have_received(:look_at).once
        end
      end
    end
  end
end
