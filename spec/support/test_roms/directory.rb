# frozen_string_literal: true

module TestRoms
  # Where the fetched files are.
  DIRECTORY = File.expand_path('../../fixtures/test_roms', __dir__)
  FETCH_COMMAND = 'bundle exec rake test_roms:fetch'
end
