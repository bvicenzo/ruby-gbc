# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/config'
require 'ruby/gbc/frontends/controls'

RSpec.describe Ruby::Gbc::Frontends::Config do
  describe '.new' do
    context 'when nothing is chosen' do
      # The letters are where they are on a gamepad of Nintendo: A on the right, and B the lowest.
      it 'has the defaults', :aggregate_failures do
        config = described_class.new

        expect(config.keys).to include(a: %w[x], b: %w[z], select: %w[right_shift], start: %w[enter])
        expect(config.keys).to include(up: %w[up], down: %w[down], left: %w[left], right: %w[right])
        expect(config.gamepad_buttons).to include(
          a: %w[right_face_right right_face_up],
          b: %w[right_face_down right_face_left],
          select: %w[middle_left],
          start: %w[middle_right]
        )
        expect(config.gamepad_buttons).to include(
          up: %w[left_face_up left_stick_up],
          down: %w[left_face_down left_stick_down],
          left: %w[left_face_left left_stick_left],
          right: %w[left_face_right left_stick_right]
        )
      end

      it 'has the same actions for the keys and for the gamepad' do
        config = described_class.new

        expect(config.keys.keys).to eq(config.gamepad_buttons.keys)
      end
    end
  end

  describe 'DEFAULT_KEYS' do
    it 'opens the menu with Escape, and quits with none' do
      expect(described_class::DEFAULT_KEYS).to include(menu: %w[escape], quit: [])
    end
  end

  describe 'DEFAULT_GAMEPAD_BUTTONS' do
    it 'opens the menu with L and R together, so that a gamepad is enough to leave a game' do
      expect(described_class::DEFAULT_GAMEPAD_BUTTONS).to include(menu: %w[both_triggers_1])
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

    context 'when a quote does not end' do
      let(:text) { "keys:\n  a: \"x\n  b: z\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 2: this is not YAML/)
      end
    end

    context 'when a line has too few spaces' do
      let(:text) { "# mine\nkeys:\n  a: [x,\n    space]\n b: z\n  start: n\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 5: this is not YAML/)
      end
    end

    context 'when a line starts with a tab' do
      let(:text) { "keys:\n  a: x\n\tb: z\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 3: this is not YAML/)
      end
    end

    context 'when a line is not text in UTF-8' do
      let(:text) { "keys:\n  a: x\n  b: \xFF\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, /\Aline 3: this is not YAML/)
      end
    end

    context 'when there are two files in one' do
      let(:text) { "keys:\n  a: x\n---\nkeys:\n  a: z\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: there is a second file here, after the ---')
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
        message = /\Aline 3: "keypad" is none of keys, gamepad, gamepad_mappings, roms_directory, volume, scale, /

        expect { described_class.parse(text, **names) }.to raise_error(described_class::InvalidConfig, message)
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

    context 'when a section is null' do
      let(:text) { "keys: ~\n" }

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
          .to raise_error(described_class::InvalidConfig, 'line 3: this should be a name or a text, written here')
      end
    end

    context 'when two actions have the same key' do
      let(:text) { "keys:\n  a: space\n  b: [z, space]\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 3: space is already of a')
      end
    end

    context 'when an action has nothing after it' do
      let(:text) { "keys:\n  a:\n" }

      it 'raises InvalidConfig, with the line' do
        expect { described_class.parse(text, **names) }
          .to raise_error(described_class::InvalidConfig, 'line 2: a has nothing: write [] if it should have no key')
      end
    end

    context 'when an action gets one key' do
      let(:text) { "keys:\n  start: space\n" }

      it 'has it, and the others keep theirs' do
        expect(described_class.parse(text, **names).keys).to include(start: %w[space], a: %w[x], menu: %w[escape])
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

    context 'when the mappings of gamepads are not lines of the list that programs share' do
      let(:text) { "gamepad_mappings: nonsense\n" }

      it 'raises InvalidConfig' do
        expect { described_class.parse(text, **names) }.to raise_error(
          described_class::InvalidConfig,
          'line 1: "nonsense" is not a line of SDL_GameControllerDB'
        )
      end
    end

    context 'when there are mappings of gamepads' do
      let(:text) { "gamepad_mappings: |\n  # mine\n  #{'0' * 32},Some Gamepad,a:b2,\n" }

      it 'keeps them' do
        expect(described_class.parse(text, **names).gamepad_mappings)
          .to eq("# mine\n#{'0' * 32},Some Gamepad,a:b2,\n")
      end
    end

    context 'when there is a folder with the games' do
      let(:text) { 'roms_directory: ~/games' }

      it('keeps it as it is') { expect(described_class.parse(text, **names).roms_directory).to eq('~/games') }
    end

    context 'when the folder with the games is only the home' do
      let(:text) { 'roms_directory: ~' }

      it('keeps it, though it means nothing in YAML') do
        expect(described_class.parse(text, **names).roms_directory).to eq('~')
      end
    end

    context 'when the folder with the games has no value' do
      let(:text) { 'roms_directory:' }

      it { expect(described_class.parse(text, **names).roms_directory).to be_nil }
    end

    context 'when the file has no settings' do
      let(:text) { "volume:\n" }

      it 'has the defaults' do
        expect(described_class.parse(text, **names).settings).to eq(
          volume: 100,
          scale: 4,
          full_screen: false,
          fit: 'largest',
          colour_correction: true,
          model: nil,
          palette: nil
        )
      end
    end

    context 'when the file has settings' do
      let(:text) do
        <<~YAML
          volume: 70
          scale: 2
          full_screen: yes
          fit: whole
          colour_correction: no
          model: cgb
          palette: up+a
        YAML
      end

      it 'has them' do
        expect(described_class.parse(text, **names).settings).to eq(
          volume: 70,
          scale: 2,
          full_screen: true,
          fit: 'whole',
          colour_correction: false,
          model: 'cgb',
          palette: 'up+a'
        )
      end
    end

    context 'when a setting has a value that it cannot have' do
      let(:text) { "scale: 2\nvolume: 75\n" }

      it 'raises InvalidConfig, with the line and what it can have' do
        message = 'line 2: "75" should be 0, 10, 20 and so on, up to 100'

        expect { described_class.parse(text, **names) }.to raise_error(described_class::InvalidConfig, message)
      end
    end
  end

  describe '#bind' do
    subject(:config) { described_class.new }

    context 'when the action that had the input has another' do
      it 'gives it to the new one, and only that', :aggregate_failures do
        changed = config.bind(:gamepad_buttons, :b, 'right_face_up')

        expect(changed.gamepad_buttons).to include(a: %w[right_face_right], b: %w[right_face_up])
        expect(changed.gamepad_buttons).to include(start: %w[middle_right])
        expect(changed.keys).to eq(config.keys)
      end
    end

    context 'when it is the last input of an action of the window' do
      it('takes it, because that can do without') do
        expect(config.bind(:keys, :a, 'm').keys).to include(a: %w[m], mute: [])
      end
    end

    # Without them nobody could go through the menus, not even to put this right.
    context 'when it is the last input of a button of the console' do
      it 'gives that button what the action had' do
        expect(config.bind(:keys, :a, 'down').keys).to include(a: %w[down], down: %w[x])
      end

      it 'leaves it there, if the action had nothing to give' do
        expect(config.bind(:keys, :quit, 'down').keys).to include(quit: [], down: %w[down])
      end
    end
  end

  describe '#restore' do
    subject(:config) { described_class.new }

    it 'gives the action its defaults again, and takes them from the others' do
      expect(config.bind(:keys, :b, 'x').bind(:keys, :a, 'space').restore(:keys, :a).keys)
        .to include(a: %w[x], b: %w[space])
    end

    # The way into the menu is the way out of everything.
    it 'leaves to the menu what it has' do
      expect(config.bind(:keys, :menu, 'x').restore(:keys, :a).keys).to include(a: %w[escape], menu: %w[x])
    end
  end

  describe '#restore_all' do
    it 'has the defaults of that device, and what the other had', :aggregate_failures do
      config = described_class.new.bind(:keys, :b, 'x').bind(:gamepad_buttons, :b, 'middle').restore_all(:keys)

      expect(config.keys).to eq(described_class::DEFAULT_KEYS)
      expect(config.gamepad_buttons).to include(b: %w[middle])
    end

    it 'leaves the way into the menu as it is' do
      config = described_class.new.bind(:keys, :menu, 'm').restore_all(:keys)

      expect(config.keys).to include(menu: %w[m], mute: [])
    end

    it 'leaves a button of the console with what it has, when the menu has its default' do
      config = described_class.new.bind(:keys, :menu, 'x').restore_all(:keys)

      expect(config.keys).to include(menu: %w[x], a: %w[escape])
    end
  end

  describe '#with_changes' do
    let(:before) { described_class.new }

    it 'has what changed, and the rest as it was', :aggregate_failures do
      in_the_file = described_class.new(roms_directory: '~/games').with_setting(:scale, 2).bind(:keys, :b, 'k')
      after = before.with_setting(:volume, 30).bind(:gamepad_buttons, :a, 'middle')
      changed = in_the_file.with_changes(before:, after:)

      expect(changed).to have_attributes(roms_directory: '~/games', keys: in_the_file.keys)
      expect(changed.gamepad_buttons).to eq(after.gamepad_buttons)
      expect(changed.settings).to include(volume: 30, scale: 2)
    end
  end

  describe '#owner_of' do
    subject(:config) { described_class.new }

    context 'when no action has the input' do
      it { expect(config.owner_of(:keys, 'space')).to be_nil }
    end

    context 'when an action has it' do
      it { expect(config.owner_of(:keys, 'z')).to eq(:b) }
    end
  end

  describe '#to_yaml' do
    let(:names) { { key_names: %w[x z y space escape], gamepad_button_names: %w[one middle_right] } }

    context 'when all is as in the defaults' do
      it('says nothing but who wrote it') { expect(described_class.new.to_yaml).to eq(described_class::HEADER) }
    end

    context 'when something is not' do
      let(:text) { "keys:\n  b:\n  - x\n  a:\n  - z\nvolume: 70\ncolour_correction: false\n" }

      it 'says that, and nothing more' do
        config = described_class
          .new
          .bind(:keys, :b, 'x')
          .with_setting(:volume, 70)
          .with_setting(:colour_correction, false)

        expect(config.to_yaml.delete_prefix(described_class::HEADER).lines).to match_array(text.lines)
      end
    end

    context 'when everything is chosen, with words that mean something else in YAML' do
      let(:mappings) { "#{'0' * 32},My gamepad,a:b0,\n# a comment\n#{'1' * 32},#{'Long ' * 40},a:b1,\n" }

      it 'reads back as the same' do
        config = described_class
          .new(gamepad_mappings: mappings, roms_directory: '~', settings: described_class::DEFAULT_SETTINGS)
          .bind(:keys, :a, 'y')
          .bind(:keys, :menu, 'z')
          .bind(:gamepad_buttons, :save_state, 'middle_right')
          .with_setting(:model, 'dmg')
          .with_setting(:palette, 'up+a')
          .with_setting(:scale, 7)

        expect(described_class.parse(config.to_yaml, **names)).to eq(config)
      end
    end
  end
end
