# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/config'
require 'ruby/gbc/frontends/controls'

RSpec.describe Ruby::Gbc::Frontends::Config do
  describe '.new' do
    context 'when nothing is chosen' do
      it 'has the defaults, which have every button of the console', :aggregate_failures do
        config = described_class.new

        expect(config).to have_attributes(
          keys: described_class::DEFAULT_KEYS,
          gamepad_buttons: described_class::DEFAULT_GAMEPAD_BUTTONS,
          gamepad_mappings: nil
        )
        expect(config.keys.keys).to eq(config.gamepad_buttons.keys)
        expect(config.keys.keys).to include(*Ruby::Gbc::Frontends::Controls::BUTTONS.keys)
      end
    end
  end

  describe '.parse' do
    let(:names) { { key_names: %w[x z space n], gamepad_button_names: %w[one two] } }

    context 'when the file is empty' do
      let(:text) { '' }

      it('has the defaults') { expect(described_class.parse(text, **names).keys).to eq(described_class::DEFAULT_KEYS) }
    end

    context 'when the file has only comments' do
      let(:text) { "# nothing yet\n" }

      it 'has the defaults' do
        expect(described_class.parse(text, **names).gamepad_buttons).to eq(described_class::DEFAULT_GAMEPAD_BUTTONS)
      end
    end

    context 'when the file is not YAML' do
      let(:text) { "keys:\n  a: \"x\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline \d: this is not YAML: found unexpected/)
      end
    end

    context 'when the file is not text' do
      let(:text) { "\xFF\xFE" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 1: this is not YAML/)
      end
    end

    context 'when the file is a list' do
      let(:text) { "- keys\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 1: this should be keys: and other/)
      end
    end

    context 'when a section is not one that exists' do
      let(:text) { "keys:\n  a: x\nkeypad:\n  b: z\n" }

      it 'raises InvalidConfig, with the line and what there is' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: "keypad" is none of keys, gamepad, gamepad_mappings')
      end
    end

    context 'when a section is there twice' do
      let(:text) { "keys:\n  a: x\nkeys:\n  b: z\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: keys is here for the second time')
      end
    end

    context 'when a section has nothing' do
      let(:text) { "keys:\n" }

      it('has the defaults') { expect(described_class.parse(text, **names).keys).to eq(described_class::DEFAULT_KEYS) }
    end

    context 'when a section is a text' do
      let(:text) { "keys: x\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 1: this should be a: and other/)
      end
    end

    context 'when an action is not one that exists' do
      let(:text) { "keys:\n  jump: x\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 2: "jump" is none of a, b, select, start/)
      end
    end

    context 'when a key is not one that exists' do
      let(:text) { "keys:\n  b: z\n  a: spacebar\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: "spacebar" is not the name of a key')
      end
    end

    context 'when a gamepad button is not one that exists' do
      let(:text) { "gamepad:\n  a:\n    - one\n    - x\n" }

      it 'raises InvalidConfig, with the line in the list' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 4: "x" is not the name of a gamepad button')
      end
    end

    context 'when the input of an action is neither a name nor a list of them' do
      let(:text) { "keys:\n  a:\n    b: x\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: this should be a text')
      end
    end

    context 'when two actions have the same key' do
      let(:text) { "keys:\n  a: space\n  b: [z, space]\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: space is already of a')
      end
    end

    context 'when an action gets one key' do
      let(:text) { "keys:\n  start: space\n" }

      it 'has it, and the others keep theirs' do
        expect(described_class.parse(text, **names).keys).to include(start: %w[space], a: %w[x], quit: %w[escape])
      end
    end

    # YAML has many ways to write what is true or false, and a letter alone was one of them.
    context 'when the key is N' do
      let(:text) { "keys:\n  a: n\n" }

      it('is that key') { expect(described_class.parse(text, **names).keys).to include(a: %w[n]) }
    end

    context 'when an action gets a list of keys' do
      let(:text) { "keys:\n  a: [x, space]\n" }

      it('has them all') { expect(described_class.parse(text, **names).keys).to include(a: %w[x space]) }
    end

    context 'when an action gets an empty list' do
      let(:text) { "keys:\n  quit: []\n" }

      it('has no key') { expect(described_class.parse(text, **names).keys).to include(quit: []) }
    end

    context 'when an action gets the default key of another' do
      let(:text) { "keys:\n  a: z\n" }

      it('takes it from the other') { expect(described_class.parse(text, **names).keys).to include(a: %w[z], b: []) }
    end

    context 'when the gamepad gets a button for an action' do
      let(:text) { "gamepad:\n  save_state: one\n" }

      it 'has it, and the keys are the same', :aggregate_failures do
        config = described_class.parse(text, **names)

        expect(config.gamepad_buttons).to include(save_state: %w[one], start: %w[middle_right])
        expect(config.keys).to eq(described_class::DEFAULT_KEYS)
      end
    end

    context 'when there are mappings of gamepads' do
      let(:text) { "gamepad_mappings: \"0300,Some Gamepad,a:b2,\"\n" }

      it 'keeps them' do
        expect(described_class.parse(text, **names).gamepad_mappings).to eq('0300,Some Gamepad,a:b2,')
      end
    end
  end
end
