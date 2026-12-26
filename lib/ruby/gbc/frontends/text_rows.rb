# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # Breaks a text into rows, between its words. A word that is longer than a row, such as a path, is broken too.
      module TextRows
        def self.of(text, columns:)
          text.scan(/\S{1,#{columns}}/).each_with_object([]) do |word, rows|
            longer = [rows.last, word].compact.join(' ')
            longer.size > columns || rows.empty? ? rows << word : rows[-1] = longer
          end
        end
      end
    end
  end
end
