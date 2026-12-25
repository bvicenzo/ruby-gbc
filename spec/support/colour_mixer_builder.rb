# frozen_string_literal: true

# A mixer of the Color in which each colour is another number.
module ColourMixerBuilder
  FIRST_OF_BACKGROUND = 100
  FIRST_OF_OBJECTS = 200

  def self.with(...)
    Ruby::Gbc::Cgb::PixelMixer.new(...).tap do |mixer|
      Ruby::Gbc::Cgb::PaletteMemory::COLOURS.times do |place|
        mixer.change_background_colour(place, FIRST_OF_BACKGROUND + place)
        mixer.change_object_colour(place, FIRST_OF_OBJECTS + place)
      end
    end
  end
end
