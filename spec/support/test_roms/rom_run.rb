# frozen_string_literal: true

module TestRoms
  # What a test ROM said: `outcome` is `:passed`, `:failed` or `:no_answer`, and `details` is its own words.
  RomResult = Data.define(:outcome, :details) do
    def passed? = outcome == :passed
  end

  # Runs a test ROM until it says whether it passed. It listens to the four ways in which the suites do it
  # (docs/test-roms.md): a text through the serial port, a text in the RAM of the cartridge, values in high RAM, and
  # values in the registers. The limit is a time of the emulated console, so the result does not depend on how fast this
  # computer is.
  class RomRun
    # A minute of the console. The longest of these ROMs takes less.
    LIMIT_IN_FRAMES = 60 * 60

    def self.from_file(path, **) = new(Ruby::Gbc::Cartridge::Loader.from_file(path), **)

    # `model_name` is one of the names of `Ruby::Gbc::Models`.
    def initialize(
      cartridge,
      cable: SerialText.new,
      limit_in_frames: LIMIT_IN_FRAMES,
      model_name: Ruby::Gbc::Models::DMG
    )
      model = Ruby::Gbc::Models.choose(cartridge.header, model_name)
      @console = Ruby::Gbc::Console.new(cartridge:, model:, link: cable)
      @reports = [cable, CartridgeRamText.new(@console.bus), HighRamValue.new(@console, title: cartridge.header.title)]
      @registers = RegisterValues.new(@console)
      @limit_in_frames = limit_in_frames
    end

    def result
      (1..@limit_in_frames).each do |frame|
        found = run_until_dot(frame * Ruby::Gbc::Ppu::FrameTiming::DOTS_PER_FRAME)
        return found if found
      end

      RomResult.new(outcome: :no_answer, details: @reports.map(&:text).join)
    end

    private

    # The registers have the answer only at one instruction, so they are watched at each; the texts stay where they are.
    def run_until_dot(dot)
      while @console.bus.elapsed_dots < dot
        found = @registers.result
        return found if found

        @console.step
      end

      @reports.lazy.filter_map(&:result).first
    end
  end
end
