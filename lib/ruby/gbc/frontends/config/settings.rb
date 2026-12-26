# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Config
        YES_OR_NO = {
          by_text: { 'yes' => true, 'no' => false, 'true' => true, 'false' => false }, takes: 'yes or no'
        }.freeze

        # The choices that have one value each.
        SETTINGS = {
          volume: Setting.numbers(Volume::LEVELS, default: Volume::LOUDEST, takes: '0, 10, 20 and so on, up to 100'),
          scale: Setting.numbers(
            Window::Scale::CHOICES,
            default: Window::Scale::DEFAULT,
            takes: "a number from #{Window::Scale::CHOICES.first} to #{Window::Scale::CHOICES.last}"
          ),
          full_screen: Setting.new(default: false, **YES_OR_NO),
          fit: Setting.names(Window::Fit::NAMES, default: Window::Fit::LARGEST),
          colour_correction: Setting.new(default: true, **YES_OR_NO),
          model: Setting.names(Models::NAMES),
          palette: Setting.names(Cgb::CompatibilityPalettes.names)
        }.freeze
        DEFAULT_SETTINGS = SETTINGS.transform_values(&:default).freeze

        # All that a file can name.
        SECTIONS = ['keys', 'gamepad', 'gamepad_mappings', 'roms_directory', *SETTINGS.keys.map(&:to_s)].freeze
      end
    end
  end
end
