# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Config
        # A choice of the config file that has one value: what it is when nobody says, and the values that it can have
        # by the text of each, in their order. `takes` tells them to who made a mistake.
        Setting = Data.define(:default, :by_text, :takes)

        class Setting
          def self.numbers(numbers, default:, takes:) = new(default:, by_text: numbers.to_h { [it.to_s, it] }, takes:)

          # Names, or none of them when nobody says, unless one is the default.
          def self.names(names, default: nil) = new(default:, by_text: names.to_h { [it, it] }, takes: names.join(', '))

          # To choose nothing is a choice too, when that is the default.
          def values = (default.nil? ? [nil] : []) + by_text.values.uniq

          # From an Entry. Raises InvalidConfig.
          def read(entry)
            by_text.fetch(entry.text) { entry.wrong("#{entry.text.inspect} should be #{takes}") }
          end
        end
      end
    end
  end
end
