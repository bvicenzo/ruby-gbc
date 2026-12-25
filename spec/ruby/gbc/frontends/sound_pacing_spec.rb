# frozen_string_literal: true

require 'ruby/gbc/frontends/sound_pacing'
require 'ruby/gbc/frontends/window'

RSpec.describe Ruby::Gbc::Frontends::SoundPacing do
  # A frame has 70224 dots, and a second 4194304 (https://gbdev.io/pandocs/Rendering.html): 803.65 samples.
  describe 'CHUNK' do
    it('is the first whole number of samples where a frame fits') { expect(described_class::CHUNK).to eq(804) }
  end

  describe '#play' do
    subject(:pacing) { described_class.new(stream:) }

    context 'when there is less than a chunk' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room?: true, submit: nil) }

      it 'keeps the samples for the next time', :aggregate_failures do
        pacing.play([1] * 1606)
        expect(stream).not_to have_received(:submit)

        pacing.play([2] * 4)
        expect(stream).to have_received(:submit).with(([1] * 1606) + ([2] * 2)).once
      end
    end

    context 'when there is a chunk but the stream has no room' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room?: false, submit: nil) }

      # The double would complain about any other message, such as the one that waits.
      it 'does not wait' do
        pacing.play([1] * 1608)

        expect(stream).not_to have_received(:submit)
      end
    end

    context 'when there are two chunks and the stream has room' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room?: true, submit: nil) }

      it 'submits both, in order', :aggregate_failures do
        pacing.play(([1] * 1608) + ([2] * 1608))

        expect(stream).to have_received(:submit).with([1] * 1608).ordered
        expect(stream).to have_received(:submit).with([2] * 1608).ordered
      end
    end
  end

  describe '#wait' do
    subject(:pacing) { described_class.new(stream:) }

    context 'when there is no chunk left' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room_within?: true) }

      it 'does not wait' do
        pacing.play([1] * 1606)
        pacing.wait

        expect(stream).not_to have_received(:room_within?)
      end
    end

    # A chunk lasts 0.01675 seconds, and a stream holds two.
    context 'when there is a chunk left' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room?: false, submit: nil) }

      context 'but the stream has stopped' do
        before { allow(stream).to receive(:room_within?).and_return(false) }

        it 'gives the chunk up, and from then on waits as long as a frame lasts', :aggregate_failures do
          2.times do
            pacing.play([1] * 1608)
            pacing.wait
          end

          expect(stream).to have_received(:room_within?).with(0.0335).ordered
          expect(stream).to have_received(:room_within?).with(0.01675).ordered
          expect(stream).not_to have_received(:submit)
        end
      end

      context 'and the stream has room some time later' do
        before { allow(stream).to receive(:room_within?).and_return(true) }

        it 'submits the chunk' do
          pacing.play([1] * 1608)
          pacing.wait

          expect(stream).to have_received(:submit).with([1] * 1608).once
        end
      end

      context 'and the stream has room again after it stopped' do
        before { allow(stream).to receive(:room_within?).and_return(false, true) }

        it 'waits as long as before' do
          3.times do
            pacing.play([1] * 1608)
            pacing.wait
          end

          expect(stream).to have_received(:room_within?).with(0.0335).twice
        end
      end
    end
  end

  # What is heard when the sound card has nothing to play. If there is still room after a chunk, there was room for two,
  # so it had nothing.
  describe '#gaps' do
    subject(:pacing) { described_class.new(stream:) }

    let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, submit: nil) }

    context 'when the stream was never full' do
      before { allow(stream).to receive(:room?).and_return(true) }

      it 'has none: the sound is only starting' do
        expect { pacing.play([1] * 1608) }.not_to change(pacing, :gaps).from(0)
      end
    end

    context 'when the stream was full' do
      context 'and a chunk fills it again' do
        before { allow(stream).to receive(:room?).and_return(true, false, true, false) }

        it 'has none' do
          pacing.play([1] * 1608)

          expect { pacing.play([1] * 1608) }.not_to change(pacing, :gaps).from(0)
        end
      end

      context 'and there is still room after a chunk' do
        before { allow(stream).to receive(:room?).and_return(true, false, true) }

        it 'has one more each time' do
          pacing.play([1] * 1608)

          expect { 2.times { pacing.play([1] * 1608) } }.to change(pacing, :gaps).from(0).to(2)
        end
      end
    end
  end
end
