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
        # Those that the window shows at once.
        OF_THE_WINDOW = %i[scale fit colour_correction].freeze

        # The Frontends::Config, with the changes.
        attr_reader :config

        # `options` has those of Frontends::Config::SETTINGS that the command line named. Raises what
        # `ConfigFile#read` raises.
        def initialize(config_file, options: {})
          @config_file = config_file
          @options = options
          @orders = options.keys
          @config = config_file.read
          @written = @config
        end

        # From now on the window is as they say, and changes with them.
        def rule(window)
          @window = window
          window.follow(@config)
          window.colour_correction = chosen(:colour_correction)
          window.fit = chosen(:fit)
          window.full_screen = chosen(:full_screen)
          @full_screen_written = window.full_screen?
          window.volume = Frontends::Volume.new(percent: chosen(:volume))
        end

        def chosen(setting) = @options.fetch(setting) { @config.settings.fetch(setting) }

        # Whether the command line asked for it, and who plays did not change their mind on the screen. The palette that
        # it asked for was for the console that it asked for.
        def ordered?(setting) = @orders.include?(setting)

        # What is on now. The keys change the volume and the full screen too, and a size that does not fit the monitor
        # is made smaller.
        def value(setting)
          case setting
          when :volume then @window.volume.percent
          when :scale then @window.scale
          when :full_screen then @window.full_screen?
          else chosen(setting)
          end
        end

        def muted? = @window.volume.muted

        # Those that there are to choose from, in their order. The window may have come from a larger monitor, so its
        # size is always one of them.
        def values(setting)
          return (1..@window.largest_scale).to_a.union([@window.scale]).sort if setting == :scale

          Frontends::Config::SETTINGS.fetch(setting).values
        end

        def change(setting, value)
          return @window.volume = Frontends::Volume.new(percent: value) if setting == :volume
          return @window.full_screen = value if setting == :full_screen
          return if value == self.value(setting)

          @options = @options.except(setting)
          @orders -= setting == :model ? %i[model palette] : [setting]
          @config = @config.with_setting(setting, value)
          @window.public_send(:"#{setting}=", value) if OF_THE_WINDOW.include?(setting)
        end

        # For the keys and the buttons.
        def config=(config)
          @config = config
          @window.follow(config)
        end

        # Writes the file, if something changed. Gives nil, or a sentence that says why it could not. The file is read
        # again, because somebody may have changed it meanwhile.
        def save
          changed = with_what_the_keys_change
          return if changed == @written

          @config_file.write(@config_file.read.with_changes(before: @written, after: changed))
          @config = @written = changed
          @full_screen_written = @window.full_screen?
          nil
        rescue Frontends::Config::InvalidConfig, SystemCallError => error
          "the settings were not saved: #{ErrorSentence.reason(error)}"
        end

        private

        # The full screen is written only if somebody changed it: it may have come from the command line, or the system
        # may not have let the window fill the monitor.
        def with_what_the_keys_change
          full_screen = @window.full_screen?
          config = @config.with_setting(:volume, @window.volume.percent)

          full_screen == @full_screen_written ? config : config.with_setting(:full_screen, full_screen)
        end
      end
    end
  end
end
