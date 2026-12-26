# frozen_string_literal: true

require_relative 'user_folder'

module Ruby
  module Gbc
    # Where the data of the user is, such as the saves.
    class DataFolder < UserFolder
      VARIABLE = 'XDG_DATA_HOME'
      USUAL = %w[.local share].freeze
    end
  end
end
