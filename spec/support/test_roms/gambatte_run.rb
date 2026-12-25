# frozen_string_literal: true

module TestRoms
  # Runs a ROM of Gambatte, and says whether the DMG shows what the name of its file has: digits on the screen, or
  # whether there is any sound. In `late_1_dmg08_out3_cgb04c_outaudio1`, the DMG draws a 3, and the Color sounds.
  class GambatteRun
    # Gambatte looks at the screen, and listens, after these (`game-boy-test-roms-howto.md` in its folder).
    FRAMES = 15
    # What follows `out` in the first answer that is for the DMG. `xout` is something that a console should not do.
    DMG_ANSWER = /dmg08(?!_x)[^.]*?_out(?<answer>audio[01]|\h+)/

    # The answer in a name, or nil when there is none for the DMG.
    def self.answer_in(path) = File.basename(path)[DMG_ANSWER, :answer]&.downcase

    def initialize(path)
      @path = path
      @expected = self.class.answer_in(path)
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
      @console ||= Ruby::Gbc::Console
        .new(cartridge: Ruby::Gbc::Cartridge::Loader.from_file(@path))
        .tap { |console| FRAMES.times { console.run_frame } }
    end
  end
end
