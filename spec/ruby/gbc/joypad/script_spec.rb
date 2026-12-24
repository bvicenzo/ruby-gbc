# frozen_string_literal: true

require 'tempfile'

RSpec.describe Ruby::Gbc::Joypad::Script do
  describe '#buttons_at' do
    subject(:script) do
      described_class.parse(<<~YAML)
        - frame: 10
          held: [start]
        - frame: 12
          held: []
        - frame: 20
          held: [right, a]
      YAML
    end

    it('has nothing held before its first entry') { expect(script.buttons_at(9)).to eq(0) }

    it 'has the buttons of an entry from its frame until the next', :aggregate_failures do
      expect(script.buttons_at(10)).to eq(Ruby::Gbc::Joypad::START)
      expect(script.buttons_at(11)).to eq(Ruby::Gbc::Joypad::START)
      expect(script.buttons_at(12)).to eq(0)
    end

    it 'has those of the last entry until the end' do
      expect(script.buttons_at(100_000)).to eq(Ruby::Gbc::Joypad::RIGHT | Ruby::Gbc::Joypad::A)
    end
  end

  describe '.parse' do
    it 'knows the eight buttons by their names' do
      script = described_class.parse('[{ frame: 0, held: [right, left, up, down, a, b, select, start] }]')

      expect(script.buttons_at(0)).to eq(0b1111_1111)
    end

    it('counts once a button that is written twice') do
      expect(described_class.parse('- { frame: 0, held: [a, a] }').buttons_at(0)).to eq(Ruby::Gbc::Joypad::A)
    end

    it('takes an empty text as a script that holds nothing') do
      expect(described_class.parse('').buttons_at(0)).to eq(0)
    end

    it 'refuses a text that is not YAML' do
      expect { described_class.parse('- [') }.to raise_error(described_class::Invalid, /cannot be read/)
    end

    it 'refuses YAML that makes objects, such as a date' do
      expect { described_class.parse('- { frame: 2024-01-01, held: [] }') }
        .to raise_error(described_class::Invalid, /cannot be read/)
    end

    it 'refuses what is not a list of frames and buttons' do
      expect { described_class.parse('frame: 1') }
        .to raise_error(described_class::Invalid, 'an input script is a list of entries with `frame` and `held`')
    end

    it 'refuses a list of something else' do
      expect { described_class.parse('[start, a]') }
        .to raise_error(described_class::Invalid, 'an input script is a list of entries with `frame` and `held`')
    end

    it 'refuses a single value' do
      expect { described_class.parse('false') }
        .to raise_error(described_class::Invalid, 'an input script is a list of entries with `frame` and `held`')
    end

    it 'refuses an entry with no frame' do
      expect { described_class.parse('- held: [a]') }
        .to raise_error(described_class::Invalid, 'the entry 1 of the input script needs a whole `frame`, from 0 on')
    end

    it 'refuses an entry with a frame that is not a whole number' do
      expect { described_class.parse('[{ frame: 1, held: [] }, { frame: 1.5, held: [] }]') }
        .to raise_error(described_class::Invalid, 'the entry 2 of the input script needs a whole `frame`, from 0 on')
    end

    it 'refuses a frame before the first' do
      expect { described_class.parse('- { frame: -1, held: [] }') }
        .to raise_error(described_class::Invalid, 'the entry 1 of the input script needs a whole `frame`, from 0 on')
    end

    it 'refuses a frame that does not come after the one before' do
      expect { described_class.parse('[{ frame: 5, held: [] }, { frame: 5, held: [a] }]') }
        .to raise_error(described_class::Invalid, 'the frame 5 of the input script does not come after the 5')
    end

    it 'refuses a frame that goes back' do
      expect { described_class.parse('[{ frame: 5, held: [] }, { frame: 4, held: [a] }]') }
        .to raise_error(described_class::Invalid, 'the frame 4 of the input script does not come after the 5')
    end

    it 'refuses a button that does not exist' do
      expect { described_class.parse('- { frame: 1, held: [fire] }') }
        .to raise_error(described_class::Invalid, /^the entry 1 of the input script has no button "fire": .* start$/)
    end

    it 'refuses an entry that does not say which buttons are held' do
      expect { described_class.parse('- frame: 1') }
        .to raise_error(described_class::Invalid, 'the entry 1 of the input script needs `held`, a list of buttons')
    end

    it 'refuses buttons that are not in a list' do
      expect { described_class.parse('- { frame: 1, held: a }') }
        .to raise_error(described_class::Invalid, 'the entry 1 of the input script needs `held`, a list of buttons')
    end
  end

  describe '.load' do
    it 'reads the script from a file' do
      Tempfile.create('script') do |file|
        file.write('- { frame: 3, held: [b] }')
        file.flush

        expect(described_class.load(file.path).buttons_at(3)).to eq(Ruby::Gbc::Joypad::B)
      end
    end
  end
end
