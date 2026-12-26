# frozen_string_literal: true

require 'ruby/gbc/command_line'

RSpec.describe Ruby::Gbc::CommandLine::Preferences do
  describe '#rule' do
    subject(:preferences) { described_class.new(config_file, options: { colour_correction: false }) }

    let(:config) { Ruby::Gbc::Frontends::Config.new.with_setting(:volume, 30).with_setting(:full_screen, true) }
    let(:config_file) { instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: config) }
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        follow: nil,
        'volume=': nil,
        'colour_correction=': nil,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: true
      )
    end

    it 'makes the window as the file and the command line say', :aggregate_failures do
      preferences.rule(window)

      expect(window).to have_received(:follow).with(config)
      expect(window).to have_received(:volume=).with(have_attributes(percent: 30, muted: false))
      expect(window).to have_received(:colour_correction=).with(false)
      expect(window).to have_received(:fit=).with('largest')
      expect(window).to have_received(:full_screen=).with(true)
    end
  end

  describe '#chosen' do
    subject(:preferences) { described_class.new(config_file, options: { model: 'dmg' }) }

    let(:config) { Ruby::Gbc::Frontends::Config.new.with_setting(:model, 'cgb').with_setting(:scale, 2) }
    let(:config_file) { instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: config) }

    context 'when the command line names it' do
      it('is that, whatever the file says') { expect(preferences.chosen(:model)).to eq('dmg') }
    end

    context 'when only the file does' do
      it { expect(preferences.chosen(:scale)).to eq(2) }
    end
  end

  describe '#value' do
    subject(:preferences) { described_class.new(config_file) }

    let(:config_file) do
      instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: Ruby::Gbc::Frontends::Config.new)
    end
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        follow: nil,
        'volume=': nil,
        'colour_correction=': nil,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: false,
        scale: 3,
        volume: Ruby::Gbc::Frontends::Volume.new(percent: 10)
      )
    end

    before { preferences.rule(window) }

    context 'when it is the volume' do
      it('is that of the window, which the keys change') { expect(preferences.value(:volume)).to eq(10) }
    end

    context 'when it is the size' do
      it('is that of the window, which may be smaller') { expect(preferences.value(:scale)).to eq(3) }
    end

    context 'when it is the full screen' do
      it('is that of the window, which the keys change') { expect(preferences.value(:full_screen)).to be(false) }
    end

    context 'when the window has nothing to do with it' do
      it('is what was chosen') { expect(preferences.value(:model)).to be_nil }
    end
  end

  describe '#values' do
    subject(:preferences) { described_class.new(config_file) }

    let(:config_file) do
      instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: Ruby::Gbc::Frontends::Config.new)
    end
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        follow: nil,
        'volume=': nil,
        'colour_correction=': nil,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: false,
        largest_scale: 3,
        scale: 2
      )
    end

    before { preferences.rule(window) }

    context 'when they are of the size' do
      it('are those that fit the monitor') { expect(preferences.values(:scale)).to eq([1, 2, 3]) }
    end

    # It was opened on a larger one, or its monitor does not say its size.
    context 'when they are of the size, and that of the window does not fit' do
      it 'has it too' do
        allow(window).to receive(:scale).and_return(10)

        expect(preferences.values(:scale)).to eq([1, 2, 3, 10])
      end
    end

    context 'when they are of the volume' do
      it('goes from none to all') { expect(preferences.values(:volume)).to eq((0..100).step(10).to_a) }
    end

    context 'when the program may choose by itself' do
      it('starts with that') { expect(preferences.values(:model)).to eq([nil, 'dmg', 'cgb']) }
    end
  end

  describe '#change' do
    subject(:preferences) { described_class.new(config_file, options: { palette: 'up' }) }

    let(:config_file) do
      instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: Ruby::Gbc::Frontends::Config.new, write: nil)
    end
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        follow: nil,
        'volume=': nil,
        'colour_correction=': nil,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: false,
        'scale=': nil,
        scale: 2,
        volume: Ruby::Gbc::Frontends::Volume.new
      )
    end

    before { preferences.rule(window) }

    context 'when it is the volume' do
      it 'tells the window' do
        preferences.change(:volume, 20)

        expect(window).to have_received(:volume=).with(have_attributes(percent: 20))
      end
    end

    context 'when it is the size' do
      it 'tells the window' do
        preferences.change(:scale, 3)

        expect(window).to have_received(:scale=).with(3).once
      end
    end

    context 'when it is the full screen' do
      it 'tells the window' do
        preferences.change(:full_screen, true)

        expect(window).to have_received(:full_screen=).with(true).once
      end
    end

    context 'when it is how the picture fits' do
      it 'tells the window' do
        preferences.change(:fit, 'whole')

        expect(window).to have_received(:fit=).with('whole').once
      end
    end

    context 'when it is the correction of the colours' do
      it 'tells the window' do
        preferences.change(:colour_correction, false)

        expect(window).to have_received(:colour_correction=).with(false).once
      end
    end

    context 'when the command line had chosen something else' do
      it 'is the new one from now on', :aggregate_failures do
        preferences.change(:palette, 'down')

        expect(preferences.chosen(:palette)).to eq('down')
        expect(preferences).not_to be_ordered(:palette)
      end
    end

    context 'when it is the console, and the command line had asked for a palette for the other' do
      it 'has the palette as a wish from now on', :aggregate_failures do
        preferences.change(:model, 'dmg')

        expect(preferences).not_to be_ordered(:palette)
        expect(preferences.chosen(:palette)).to eq('up')
      end
    end

    # At the end of the values, a turn gives the same one again. A choice of the command line does not go to the file
    # because of that.
    context 'when it is what it was already' do
      it 'changes nothing', :aggregate_failures do
        preferences.change(:palette, 'up')
        preferences.change(:scale, 2)
        preferences.save

        expect(preferences).to be_ordered(:palette)
        expect(window).not_to have_received(:scale=)
        expect(config_file).not_to have_received(:write)
      end
    end
  end

  describe '#config=' do
    subject(:preferences) { described_class.new(config_file) }

    let(:config) { Ruby::Gbc::Frontends::Config.new }
    let(:config_file) { instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: config) }
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        follow: nil,
        'volume=': nil,
        'colour_correction=': nil,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: false
      )
    end

    it 'tells the window' do
      other = config.bind(:keys, :a, 'space')
      preferences.rule(window)
      preferences.config = other

      expect(window).to have_received(:follow).with(other).once
    end
  end

  describe '#save' do
    subject(:preferences) { described_class.new(config_file) }

    let(:config) { Ruby::Gbc::Frontends::Config.new }
    let(:config_file) { instance_double(Ruby::Gbc::CommandLine::ConfigFile, read: config, write: nil) }
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        follow: nil,
        'volume=': nil,
        'colour_correction=': nil,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: false,
        volume: Ruby::Gbc::Frontends::Volume.new
      )
    end

    before { preferences.rule(window) }

    context 'when nothing changed' do
      it 'leaves the file alone', :aggregate_failures do
        expect(preferences.save).to be_nil
        expect(config_file).not_to have_received(:write)
      end
    end

    context 'when something changed' do
      it 'writes it once, with the volume that the keys left', :aggregate_failures do
        allow(window).to receive(:volume).and_return(Ruby::Gbc::Frontends::Volume.new(percent: 60))
        preferences.change(:model, 'cgb')

        expect(Array.new(2) { preferences.save }).to eq([nil, nil])
        expect(config_file)
          .to have_received(:write).with(config.with_setting(:model, 'cgb').with_setting(:volume, 60)).once
      end
    end

    context 'when a key made the window fill the monitor' do
      it 'keeps that, and later that it does not any more', :aggregate_failures do
        allow(window).to receive(:full_screen?).and_return(true)
        preferences.save
        allow(window).to receive(:full_screen?).and_return(false)
        preferences.save

        expect(config_file).to have_received(:write).with(config.with_setting(:full_screen, true)).ordered
        expect(config_file).to have_received(:write).with(config).ordered
      end
    end

    context 'when the window fills the monitor only because the command line asked for it' do
      it 'does not keep that' do
        allow(window).to receive(:full_screen?).and_return(true)
        ordered = described_class.new(config_file, options: { full_screen: true })
        ordered.rule(window)
        ordered.save

        expect(config_file).not_to have_received(:write)
      end
    end

    context 'when the sound was only taken away' do
      it 'does not keep that' do
        allow(window).to receive(:volume).and_return(Ruby::Gbc::Frontends::Volume.new(muted: true))
        preferences.save

        expect(config_file).not_to have_received(:write)
      end
    end

    context 'when somebody changed the file meanwhile' do
      it 'keeps that too' do
        preferences.change(:model, 'cgb')
        allow(config_file).to receive(:read).and_return(config.with_setting(:palette, 'up'))
        preferences.save

        expect(config_file)
          .to have_received(:write).with(config.with_setting(:palette, 'up').with_setting(:model, 'cgb')).once
      end

      it 'leaves the file alone when it has a mistake', :aggregate_failures do
        preferences.change(:model, 'cgb')
        allow(config_file).to receive(:read).and_raise(Ruby::Gbc::Frontends::Config::InvalidConfig, 'line 2: wrong')

        expect(preferences.save).to eq('the settings were not saved: line 2: wrong')
        expect(config_file).not_to have_received(:write)
      end
    end

    context 'when the file cannot be written' do
      before { allow(config_file).to receive(:write).and_raise(Errno::ENOSPC, 'config.yml') }

      it 'gives a sentence that says why' do
        preferences.change(:model, 'cgb')

        expect(preferences.save).to eq('the settings were not saved: No space left on device')
      end
    end
  end
end
