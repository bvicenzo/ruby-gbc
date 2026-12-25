# frozen_string_literal: true

module TestRoms
  # Runs a ROM of Gambatte, and says whether a console shows what the name of its file has: digits on the screen, or
  # whether there is any sound. In `late_1_dmg08_out3_cgb04c_outaudio1`, the DMG draws a 3, and the Color sounds.
  # `model_name` is one of the names of `Ruby::Gbc::Models`, and the DMG if nobody says.
  class GambatteRun
    # Gambatte looks at the screen, and listens, after these (`game-boy-test-roms-howto.md` in its folder).
    FRAMES = 15
    # What follows `out` in the first answer that is for the console: the DMG-CPU 08, or the CPU CGB 04, revision C.
    # `xout` is something that a console should not do.
    ANSWERS = {
      Ruby::Gbc::Models::DMG => /dmg08(?!_x)[^.]*?_out(?<answer>audio[01]|\h+)/,
      Ruby::Gbc::Models::CGB => /cgb04c(?!_x)[^.]*?_out(?<answer>audio[01]|\h+)/
    }.freeze

    # The answer in a name, or nil when there is none for the console.
    def self.answer_in(path, model_name: Ruby::Gbc::Models::DMG)
      File.basename(path)[ANSWERS.fetch(model_name), :answer]&.downcase
    end

    def initialize(path, model_name: Ruby::Gbc::Models::DMG)
      @path = path
      @model_name = model_name
      @expected = self.class.answer_in(path, model_name:)
    end

    def passed? = shown == @expected

    # What the console does, written as in the names.
    def shown = @expected.start_with?('audio') ? sound : digits

    private

    # There may be more digits than those of the answer.
    def digits = ScreenText.new(console.frame_buffer).to_s[0, @expected.size].downcase

    # A level that never changes is not heard.
    def sound = console.samples.each_slice(2).uniq.one? ? 'audio0' : 'audio1'

    def console
      @console ||= build_console.tap { |console| FRAMES.times { console.run_frame } }
    end

    def build_console
      cartridge = Ruby::Gbc::Cartridge::Loader.from_file(@path)

      Ruby::Gbc::Console.new(cartridge:, model: Ruby::Gbc::Models.choose(cartridge.header, @model_name))
    end
  end
end
