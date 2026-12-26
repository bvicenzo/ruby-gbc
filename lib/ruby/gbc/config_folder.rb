# frozen_string_literal: true

require_relative 'user_folder'

module Ruby
  module Gbc
    # Where the files are in which the user says how the program should be.
    class ConfigFolder < UserFolder
      VARIABLE = 'XDG_CONFIG_HOME'
      USUAL = %w[.config].freeze
    end
  end
end
