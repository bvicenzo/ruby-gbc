# frozen_string_literal: true

require 'digest'

module Ruby
  module Gbc
    module Saves
      # The values of all the constants of a module and of those inside it, as one number. A state has copies of the
      # tables that the console uses, so one that was saved before a table changed is refused, and does not run with the
      # old table. The method is that of ruby-nes. Not a hot path: it takes a thousandth of a second.
      module ConstantsDigest
        # A SHA-256 of the names and values. The modules directly in `namespace` that `except` names are left out.
        def self.of(namespace, except: [])
          lines = []
          describe(namespace, except, lines)
          Digest::SHA256.digest(lines.sort.join("\n"))
        end

        def self.describe(namespace, except, lines)
          (namespace.constants(false) - except).each do |name|
            constant = namespace.const_get(name, false)
            next lines << "#{namespace}::#{name} = #{constant.inspect}" unless constant.is_a?(Module)

            describe(constant, [], lines) if inside?(constant, namespace)
          end
        end

        # A constant may also be another name of a module that is elsewhere.
        def self.inside?(constant, namespace) = constant.name.start_with?("#{namespace.name}::")

        private_class_method :describe, :inside?
      end
    end
  end
end
