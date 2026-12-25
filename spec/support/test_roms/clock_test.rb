# frozen_string_literal: true

module TestRoms
  # The three parts of rtc3test, the ROM of the clock of the MBC3. A menu chooses the part, and there is a picture for
  # each. Its `game-boy-test-roms-howto.md` says which buttons to press and how many seconds of the game to wait.
  module ClockTest
    ROM = 'rtc3test/rtc3test.gb'
    PARTS = {
      'basic-tests' => { times_down: 0, seconds: 13 },
      'range-tests' => { times_down: 1, seconds: 8 },
      'sub-second-writes' => { times_down: 2, seconds: 26 }
    }.freeze

    # When the menu has long been on the screen, how long a button is held, and from one press to the next.
    FIRST_PRESS = 60
    FRAMES_HELD = 5
    FRAMES_BETWEEN_PRESSES = 10
    # More than the seconds of the notes, so that the last result is surely on the screen.
    FRAMES_TO_SPARE = 60

    # What is wrong in the picture of a part, by the name of the console, for the consoles in which something is.
    def self.picture_differences(rom_path, part:)
      Ruby::Gbc::Models::NAMES
        .to_h { |model_name| [model_name, comparison(rom_path, part:, model_name:).difference] }
        .compact
    end

    def self.comparison(rom_path, part:, model_name:)
      header = Ruby::Gbc::Cartridge::Loader.from_file(rom_path).header
      times_down, seconds = PARTS.fetch(part).values_at(:times_down, :seconds)
      script = script_choosing(times_down)
      last_press = FIRST_PRESS + (times_down * FRAMES_BETWEEN_PRESSES)
      frames = last_press + (seconds * PictureComparison::FRAMES_PER_SECOND) + FRAMES_TO_SPARE
      picture_path = "#{rom_path.delete_suffix('.gb')}-#{part}-#{model_name}.png"

      PictureComparison
        .new(rom_path:, picture_path:, frames:, model: Ruby::Gbc::Models.choose(header, model_name))
        .pressing(script)
    end
    private_class_method :comparison

    def self.script_choosing(times_down)
      presses = [*Array.new(times_down, Ruby::Gbc::Joypad::DOWN), Ruby::Gbc::Joypad::A]
      changes = presses.each_with_index.flat_map do |buttons, position|
        frame = FIRST_PRESS + (position * FRAMES_BETWEEN_PRESSES)

        [change(frame, buttons), change(frame + FRAMES_HELD, 0)]
      end

      Ruby::Gbc::Joypad::Script.new(changes)
    end
    private_class_method :script_choosing

    def self.change(frame, buttons) = Ruby::Gbc::Joypad::Script::Change.new(frame:, buttons:)
    private_class_method :change
  end
end
