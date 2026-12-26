# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # How loud the game is, and whether the sound was taken away. It keeps the level meanwhile.
      Volume = Data.define(:percent, :muted)

      class Volume
        LOUDEST = 100
        STEP = 10
        LEVELS = (0..LOUDEST).step(STEP).to_a.freeze

        # `percent` is one of LEVELS.
        def initialize(percent: LOUDEST, muted: false) = super

        def down = with(percent: [percent - STEP, 0].max, muted: false)

        def up = with(percent: [percent + STEP, LOUDEST].min, muted: false)

        def toggle_mute = with(muted: !muted)

        # What the samples are multiplied by. The ear hears less of a change when the sound is loud, so with the square
        # every step sounds alike, or nearly. That it is the square, and not another curve, is our choice.
        def gain = muted ? 0.0 : (percent.fdiv(LOUDEST)**2)

        def to_s = muted ? 'no sound' : "volume #{percent}%"
      end
    end
  end
end
