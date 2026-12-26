# frozen_string_literal: true

module Ruby
  module Gbc
    # The two moments that a console may start from: when its boot ROM ends, or when it is turned on. Both answer the same
    # names, which `Console` reads while it builds its parts.
    module Start
    end
  end
end

require_relative 'start/after_boot'
require_relative 'start/turned_on'
