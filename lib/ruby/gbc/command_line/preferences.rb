# frozen_string_literal: true

require_relative '../error_sentence'
require_relative '../frontends/config'
require_relative '../frontends/volume'

module Ruby
  module Gbc
    class CommandLine
      # What who plays chose, on the command line and in the config file, and what they change meanwhile on the screens.
      # A choice of the command line wins over the file, but only for this run: it is not written in the file.
      class Preferences
        # The Frontends::Config, with the changes.
        attr_reader :config

        # `options` has those of Frontends::Config::SETTINGS that the command line named. Raises what
        # `ConfigFile#read` raises.
        def initialize(config_file, options: {})
          @config_file = config_file
          @options = options
          @config = config_file.read
          @written = @config
        end

        # From now on the window is as they say, and changes with them.
        def rule(window)
          @window = window
          window.follow(@config)
          window.colour_correction = chosen(:colour_correction)
          window.volume = Frontends::Volume.new(percent: chosen(:volume))
        end

        def chosen(setting) = @options.fetch(setting) { @config.settings.fetch(setting) }

        def from_command_line?(setting) = @options.has_key?(setting)

        # What is on now. The keys change the volume too, and a size that does not fit the monitor is made smaller.
        def value(setting)
          case setting
          when :volume then @window.volume.percent
          when :scale then @window.scale
          else chosen(setting)
          end
        end

        def muted? = @window.volume.muted

        # Those that there are to choose from, in their order.
        def values(setting)
          return (1..@window.largest_scale).to_a if setting == :scale

          Frontends::Config::SETTINGS.fetch(setting).values
        end

        def change(setting, value)
          return @window.volume = Frontends::Volume.new(percent: value) if setting == :volume
          return if value == self.value(setting)

          @options = @options.except(setting)
          @config = @config.with_setting(setting, value)
          @window.scale = value if setting == :scale
          @window.colour_correction = value if setting == :colour_correction
        end

        # For the keys and the buttons.
        def config=(config)
          @config = config
          @window.follow(config)
        end

        # Writes the file, if something changed. Gives nil, or a sentence that says why it could not.
        def save
          changed = @config.with_setting(:volume, @window.volume.percent)
          return if changed == @written

          @config_file.write(changed)
          @config = @written = changed
          nil
        rescue SystemCallError => error
          "the settings were not saved: #{ErrorSentence.reason(error)}"
        end
      end
    end
  end
end
