# frozen_string_literal: true

module TestRoms
  # What a test ROM said: `outcome` is `:passed`, `:failed` or `:no_answer`, and `details` is its own words.
  RomResult = Data.define(:outcome, :details) do
    def passed? = outcome == :passed
  end
end
