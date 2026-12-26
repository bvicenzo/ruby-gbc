# frozen_string_literal: true

require 'psych'

module Ruby
  module Gbc
    module Frontends
      class Config
        # A value of the config file, which knows its line, so that who made a mistake finds it. It reads what Ruby's
        # YAML library makes of the text before it turns into objects, because those do not know where they were.
        class Entry
          EMPTY = ['', '~', 'null'].freeze

          # The whole file. An empty one, or one with only comments, is as one that chooses nothing. Raises
          # InvalidConfig.
          def self.of_file(text)
            document, another = Psych.parse_stream(text).children
            new(another).wrong('there is a second file here, after the ---') if another

            new(document ? document.root : Psych::Nodes::Mapping.new)
          rescue Psych::SyntaxError => error
            raise InvalidConfig, "line #{first_broken_line(text)}: this is not YAML: #{error.problem}"
          end

          # The library gives the line where the part with the mistake starts, which may be the first of the file. This
          # looks for the longest beginning of the file that is right: the mistake is in the line after it.
          def self.first_broken_line(text)
            lines = text.lines

            (lines.size - 1).downto(1).find(-> { 0 }) { |count| yaml?(lines.first(count).join) } + 1
          end

          def self.yaml?(text)
            Psych.parse_stream(text)
            true
          rescue Psych::SyntaxError
            false
          end
          private_class_method :first_broken_line, :yaml?

          def initialize(node)
            @node = node
          end

          def empty? = @node.scalar? && !@node.quoted && EMPTY.include?(@node.value)

          # The values by their names, when this has names with values. One that is empty has none. Raises
          # InvalidConfig when a name is not one of the `known`, or is there twice.
          def pairs(known)
            return {} if empty?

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
            wrong('this should be a name or a text, written here') unless @node.scalar?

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
        end
      end
    end
  end
end
