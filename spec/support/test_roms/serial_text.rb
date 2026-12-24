# frozen_string_literal: true

module TestRoms
  # The other end of the link cable, for the ROMs that send their result through it as text. Blargg's end with a line
  # that starts with "Passed" or "Failed".
  class SerialText
    # What a console with no cable receives.
    ANSWER = 0xFF

    attr_reader :text

    # `output` receives each character as it arrives.
    def initialize(output: nil)
      @text = +''
      @output = output
    end

    def exchange(byte)
      character = byte.chr
      @text << character
      @output&.print(character)

      ANSWER
    end

    # Waits for the end of the line, which has the number of the failure.
    def result
      verdict = @text[/^(Passed|Failed).*\n/, 1]
      return unless verdict

      RomResult.new(outcome: verdict.downcase.to_sym, details: @text)
    end
  end
end
