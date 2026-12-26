# frozen_string_literal: true

require 'psych'

module Ruby
  module Gbc
    module Frontends
      class Config
        # A value of the config file, which knows its line, so that who made a mistake finds it. It reads what Ruby's
        # YAML library makes of the text before it turns into objects, because those do not know where they were.
        class Entry
          # The whole file. An empty one, or one with only comments, is as one that chooses nothing.
          def self.of_file(text)
            document = Psych.parse(text)

            new(document ? document.root : Psych::Nodes::Mapping.new)
          rescue Psych::SyntaxError => error
            raise InvalidConfig, "line #{error.line}: this is not YAML: #{error.problem}"
          end

          def initialize(node)
            @node = node
          end

          # The values by their names, when this has names with values. A name with nothing after it has none. Raises
          # InvalidConfig when a name is not one of the `known`, or is there twice.
          def pairs(known)
            return {} if nothing?

            wrong("this should be #{known.first}: and other names, each in its line") unless @node.mapping?
            @node.children.each_slice(2).with_object({}) do |(name_node, value_node), values|
              name = Entry.new(name_node)
              name.check_name(known, values)
              values[name.text] = Entry.new(value_node)
            end
          end

          # The values of a list, or this one alone.
          def list = @node.sequence? ? @node.children.map { |node| Entry.new(node) } : [self]

          def text
            wrong('this should be a text') unless @node.scalar?

            @node.value
          end

          # Raises InvalidConfig, with the line.
          def wrong(message)
            raise InvalidConfig, "line #{@node.start_line + 1}: #{message}"
          end

          protected

          def check_name(known, values)
            wrong("#{text.inspect} is none of #{known.join(', ')}") unless known.include?(text)
            wrong("#{text} is here for the second time") if values.has_key?(text)
          end

          private

          def nothing? = @node.scalar? && @node.value.empty?
        end
      end
    end
  end
end
