# frozen_string_literal: true

require 'ruby/gbc/frontends/window'

# They play silence.
RSpec.describe Ruby::Gbc::Frontends::Window::SoundStream, :window do
  describe '.open' do
    context 'when the computer has no sound' do
      before do
        Ruby::Gbc::Frontends::Window::Library.load
        allow(Raylib).to receive_messages(InitAudioDevice: nil, IsAudioDeviceReady: false)
      end

      it('is nothing') { expect(described_class.open).to be_nil }
    end

    context 'when the computer has sound' do
      after { Raylib.CloseAudioDevice }

      it 'is a stream with room for two chunks', :aggregate_failures do
        stream = described_class.open

        expect(stream).to be_room
        stream.submit([0] * 1608)
        expect(stream).to be_room
        stream.submit([0] * 1608)
        expect(stream).not_to be_room
      end
    end
  end

  describe '#room_within?' do
    subject(:stream) { described_class.open }

    before { 2.times { stream.submit([0] * 1608) } }

    after { stream.close }

    context 'when the time is too short for a chunk to be played' do
      it { expect(stream).not_to be_room_within(0) }
    end

    context 'when the time is long enough' do
      it { expect(stream).to be_room_within(0.5) }
    end
  end

  describe '#toggle_mute' do
    subject(:stream) { described_class.open }

    before do
      stream
      allow(Raylib).to receive(:SetAudioStreamVolume).and_call_original
    end

    after { stream.close }

    it 'takes the sound away, and then gives it back', :aggregate_failures do
      expect { stream.toggle_mute }.to change(stream, :muted?).from(false).to(true)
      expect(Raylib).to have_received(:SetAudioStreamVolume).with(anything, 0.0)

      expect { stream.toggle_mute }.to change(stream, :muted?).to(false)
      expect(Raylib).to have_received(:SetAudioStreamVolume).with(anything, 1.0)
    end
  end

  describe '#close' do
    subject(:stream) { described_class.open }

    before { stream }

    # Such as when PulseAudio stops in the middle of a game. raylib would wait for it with no end.
    context 'when the sound system has stopped' do
      before { allow(Raylib).to receive_messages(IsAudioStreamProcessed: false, CloseAudioDevice: nil) }

      after do
        allow(Raylib).to receive(:CloseAudioDevice).and_call_original
        Raylib.CloseAudioDevice
      end

      it 'does not wait for it' do
        stream.close

        expect(Raylib).not_to have_received(:CloseAudioDevice)
      end
    end

    # Such as in a busy computer. If the card stayed open, opening it again would end the program.
    context 'when the sound system takes longer than a frame to play' do
      before { allow(Raylib).to receive(:IsAudioStreamProcessed).and_return(*Array.new(100, false), true) }

      it('frees the sound card') { expect { stream.close }.to change(Raylib, :IsAudioDeviceReady).from(true).to(false) }
    end

    context 'when the sound system plays' do
      it('frees the sound card') { expect { stream.close }.to change(Raylib, :IsAudioDeviceReady).from(true).to(false) }
    end
  end
end
