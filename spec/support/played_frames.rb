# frozen_string_literal: true

require 'ruby/gbc/frontends/run_digest'

# Plays a console for some frames, and tells its pictures and its sound by their digests.
module PlayedFrames
  def self.digests(console, count)
    pictures = Ruby::Gbc::Frontends::RunDigest.new
    sound = Ruby::Gbc::Frontends::RunDigest.new
    count.times do
      console.run_frame
      pictures.add(console.frame_buffer)
      sound.add(console.samples)
    end

    { pictures: pictures.to_s, sound: sound.to_s }
  end
end
