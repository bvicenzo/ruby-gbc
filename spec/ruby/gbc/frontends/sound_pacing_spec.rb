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
    subject(:pacing) { described_class.new(stream:, clock_pacing:) }

    let(:clock_pacing) { instance_double(Ruby::Gbc::Frontends::FramePacing, wait: nil) }

    context 'when there is no chunk left' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room_within?: true) }

      it 'does not wait', :aggregate_failures do
        pacing.play([1] * 1606)
        pacing.wait

        expect(stream).not_to have_received(:room_within?)
        expect(clock_pacing).not_to have_received(:wait)
      end
    end

    # A chunk lasts 0.01675 seconds, and a stream holds two.
    context 'when there is a chunk left' do
      let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room?: false, submit: nil) }

      context 'but the stream has stopped' do
        before do
          allow(stream).to receive(:room_within?).and_return(false)
          pacing.play([1] * 1608)
          pacing.wait
        end

        context 'and nothing else happens' do
          it 'gives the chunk up, and follows the clock', :aggregate_failures do
            expect(stream).to have_received(:room_within?).with(0.0335)
            expect(stream).not_to have_received(:submit)
            expect(clock_pacing).to have_received(:wait).once
          end
        end

        context 'and the next frame has less than a chunk' do
          before { pacing.play([2] * 1606) }

          it 'follows the clock all the same, and waits for the stream no more', :aggregate_failures do
            pacing.wait

            expect(clock_pacing).to have_received(:wait).twice
            expect(stream).to have_received(:room_within?).once
          end
        end

        context 'and it has room again' do
          before { allow(stream).to receive(:room?).and_return(true, false) }

          it 'plays the next chunk, and leaves the clock', :aggregate_failures do
            pacing.play([2] * 1608)
            pacing.wait

            expect(stream).to have_received(:submit).with([2] * 1608).once
            expect(clock_pacing).to have_received(:wait).once
          end
        end
      end

      context 'and the stream has room some time later' do
        before { allow(stream).to receive(:room_within?).and_return(true) }

        it 'submits the chunk, whatever the clock says', :aggregate_failures do
          pacing.play([1] * 1608)
          pacing.wait

          expect(stream).to have_received(:submit).with([1] * 1608).once
          expect(clock_pacing).not_to have_received(:wait)
        end
      end
    end
  end

  # What is heard when the sound card has nothing to play. If there is still room after a chunk, there was room for two,
  # so it had nothing.
  describe '#gaps' do
    subject(:pacing) { described_class.new(stream:) }

    let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, submit: nil) }

    context 'when the first chunk leaves room' do
      before { allow(stream).to receive(:room?).and_return(true) }

      it('has none: the sound is only starting') do
        expect { pacing.play([1] * 1608) }.not_to change(pacing, :gaps).from(0)
      end
    end

    # The answers are before each chunk, and after the second.
    context 'when another chunk leaves no room' do
      before { allow(stream).to receive(:room?).and_return(true, true, false) }

      it 'has none' do
        pacing.play([1] * 1608)

        expect { pacing.play([1] * 1608) }.not_to change(pacing, :gaps).from(0)
      end
    end

    # Such as in a computer that is never fast enough, where the stream is never full.
    context 'when every chunk leaves room' do
      before { allow(stream).to receive(:room?).and_return(true) }

      it 'has one for each, but the first' do
        pacing.play([1] * 1608)

        expect { 2.times { pacing.play([1] * 1608) } }.to change(pacing, :gaps).from(0).to(2)
      end
    end
  end

  describe '#start_over' do
    subject(:pacing) { described_class.new(stream:) }

    let(:stream) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, room?: true, submit: nil) }

    it 'forgets the gaps, and does not count the first chunk after it', :aggregate_failures do
      3.times { pacing.play([1] * 1608) }
      pacing.start_over
      pacing.play([1] * 1608)
      expect(pacing.gaps).to eq(0)

      pacing.play([1] * 1608)
      expect(pacing.gaps).to eq(1)
    end
  end
end
