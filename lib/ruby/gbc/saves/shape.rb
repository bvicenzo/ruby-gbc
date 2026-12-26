# frozen_string_literal: true

require 'digest'

module Ruby
  module Gbc
    module Saves
      # What the objects of a console are, whatever their values: the classes, and the names of the variables of each.
      # A state only goes back to a console of the same shape: one whose code has a new variable would find nothing in
      # it. The method is that of ruby-nes. Not a hot path: it takes some thousandths of a second.
      module Shape
        # A SHA-256 of the shape of an object and of all that it reaches.
        def self.digest(root) = Digest::SHA256.digest(descriptions(root).sort.join("\n"))

        def self.descriptions(root)
          reached = {}.compare_by_identity
          descriptions = {}
          pending = [root]
          until pending.empty?
            object = pending.pop
            next if plain?(object) || reached.has_key?(object)

            reached[object] = true
            pending.concat(contents(object))
            descriptions[description(object)] = true unless collection?(object)
          end
          descriptions.keys
        end

        def self.plain?(object)
          case object
          when Integer, Float, String, Symbol, Module, nil, true, false then true
          else false
          end
        end

        def self.collection?(object) = object.is_a?(Array) || object.is_a?(Hash)

        # The memories are lists of numbers, some of them of millions.
        def self.contents(object)
          case object
          when Array then object.grep_v(Integer)
          when Hash then object.values
          else object.instance_variables.map { |name| object.instance_variable_get(name) }
          end
        end

        def self.description(object) = "#{object.class}: #{object.instance_variables.sort.join(' ')}"

        private_class_method :descriptions, :plain?, :collection?, :contents, :description
      end
    end
  end
end
