# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Config
        # One section of the file, `keys` or `gamepad`: which inputs, keys or gamepad buttons, each action has. The file
        # gives an action one input, or a list of them, which may be empty. The other actions keep their defaults,
        # except for the inputs that the file gives to another: with `a: z`, B has no key, because Z was its only one.
        class Bindings
          # `names` are the inputs that exist, and `kind` says what they are in the messages.
          def initialize(defaults, names:, kind:)
            @defaults = defaults
            @names = names
            @kind = kind
          end

          # The names of the inputs of each action, from the Entry of the section, or from nil when the file has none.
          # Raises InvalidConfig.
          def read(section)
            return @defaults unless section

            actions = section.pairs(@defaults.keys.map(&:to_s))
            owners = {}
            chosen = actions.to_h { |action, entry| [action.to_sym, inputs_of(entry, action, owners)] }

            @defaults.transform_values { |inputs| inputs - owners.keys }.merge(chosen)
          end

          private

          # `owners` has the action of each input that the file gave until now, and gets those of this one.
          def inputs_of(entry, action, owners)
            entry.wrong("#{action} has nothing: write [] if it should have no #{@kind}") if entry.empty?

            entry.list.map do |input|
              name = input.text
              input.wrong("#{name.inspect} is not the name of a #{@kind}") unless @names.include?(name)
              input.wrong("#{name} is already of #{owners[name]}") if owners.has_key?(name)
              owners[name] = action
              name
            end
          end
        end
      end
    end
  end
end
