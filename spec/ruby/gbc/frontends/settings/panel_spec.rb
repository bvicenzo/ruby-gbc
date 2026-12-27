# frozen_string_literal: true

require 'ruby/gbc/command_line'
require 'ruby/gbc/frontends/settings'

RSpec.describe Ruby::Gbc::Frontends::Settings::Panel do
  describe '#choice' do
    subject(:panel) { described_class.new(preferences) }

    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences, value: 90, change: nil) }

    before { allow(preferences).to receive(:values).with(:volume).and_return([80, 90, 100]) }

    context 'when B is pressed' do
      it('goes back') { expect(panel.choice(Ruby::Gbc::Joypad::B)).to eq(:back) }
    end

    context 'when A is pressed' do
      it 'changes nothing', :aggregate_failures do
        expect(panel.choice(Ruby::Gbc::Joypad::A)).to be_nil
        expect(preferences).not_to have_received(:change)
      end
    end

    context 'when left is pressed' do
      it 'has the value before', :aggregate_failures do
        expect(panel.choice(Ruby::Gbc::Joypad::LEFT)).to be_nil
        expect(preferences).to have_received(:change).with(:volume, 80).once
      end
    end

    context 'when right is pressed' do
      it 'has the value after', :aggregate_failures do
        expect(panel.choice(Ruby::Gbc::Joypad::RIGHT)).to be_nil
        expect(preferences).to have_received(:change).with(:volume, 100).once
      end
    end

    context 'when left is pressed at the first value' do
      before { allow(preferences).to receive(:value).and_return(80) }

      it 'stays there' do
        panel.choice(Ruby::Gbc::Joypad::LEFT)

        expect(preferences).to have_received(:change).with(:volume, 80).once
      end
    end

    context 'when right is pressed at the last value' do
      before { allow(preferences).to receive(:value).and_return(100) }

      it 'stays there' do
        panel.choice(Ruby::Gbc::Joypad::RIGHT)

        expect(preferences).to have_received(:change).with(:volume, 100).once
      end
    end
  end

  describe '#picture' do
    subject(:panel) { described_class.new(preferences) }

    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences) }

    context 'when the program chooses what it can' do
      before do
        allow(preferences).to receive(:muted?).and_return(false)
        allow(preferences).to receive(:value).with(:volume).and_return(70)
        allow(preferences).to receive(:value).with(:scale).and_return(4)
        allow(preferences).to receive(:value).with(:full_screen).and_return(false)
        allow(preferences).to receive(:value).with(:fit).and_return('largest')
        allow(preferences).to receive(:value).with(:colour_correction).and_return(true)
        allow(preferences).to receive(:value).with(:model).and_return(nil)
        allow(preferences).to receive(:value).with(:palette).and_return(nil)
      end

      it 'has a row for each setting' do
        expect(WrittenText.rows_of(panel.picture)).to include(
          2 => '                SETTINGS',
          6 => '  ▶VOLUME         70%',
          7 => '   SIZE           4X',
          8 => '   FULLSCREEN     OFF',
          9 => '   FIT            LARGEST',
          10 => '   COLOURS        SOFT',
          11 => '   CONSOLE        AUTO',
          12 => '   PALETTE        AUTO'
        )
      end
    end

    context 'when all is chosen, and the sound was taken away' do
      before do
        allow(preferences).to receive(:muted?).and_return(true)
        allow(preferences).to receive(:value).with(:volume).and_return(70)
        allow(preferences).to receive(:value).with(:scale).and_return(12)
        allow(preferences).to receive(:value).with(:full_screen).and_return(true)
        allow(preferences).to receive(:value).with(:fit).and_return('stretch')
        allow(preferences).to receive(:value).with(:colour_correction).and_return(false)
        allow(preferences).to receive(:value).with(:model).and_return('dmg')
        allow(preferences).to receive(:value).with(:palette).and_return('right+a')
      end

      it 'has what was chosen, and what the setting in focus is about' do
        panel.choice(Ruby::Gbc::Joypad::DOWN)

        expect(WrittenText.rows_of(panel.picture)).to include(
          6 => '   VOLUME         MUTED',
          7 => '  ▶SIZE           12X',
          8 => '   FULLSCREEN     ON',
          9 => '   FIT            STRETCH',
          10 => '   COLOURS        RAW',
          11 => '   CONSOLE        GREYS',
          12 => '   PALETTE        RIGHT+A',
          29 => '           TIMES THE SIZE OF'
        )
      end
    end
  end
end
