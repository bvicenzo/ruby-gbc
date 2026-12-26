# frozen_string_literal: true

if ENV['COVERAGE']
  require 'simplecov'

  SimpleCov.start do
    enable_coverage :branch
    primary_coverage :branch
    # The default "test_frameworks" profile skips all of spec/. Specs are not measured, but the test tooling in
    # spec/support/ is, so the other default profiles are reloaded and spec/ is skipped except for support/.
    filters.clear
    load_profile 'bundler_filter'
    load_profile 'hidden_filter'
    load_profile 'root_filter'
    add_filter %r{\Aspec/(?!support/)}
  end
end

require 'ruby/gbc'
require_relative 'support/allocation_free_code'
require_relative 'support/boot_comparison'
require_relative 'support/dot_by_dot'
require_relative 'support/drawing_paths'
require_relative 'support/drawn_pixels'
require_relative 'support/fixed_line_ends'
require_relative 'support/flat_bus'
require_relative 'support/fake_full_screen'
require_relative 'support/fake_hyprland'
require_relative 'support/hidden_window'
require_relative 'support/interrupted_frame'
require_relative 'support/line_drawer_builder'
require_relative 'support/line_length'
require_relative 'support/local_roms'
require_relative 'support/object_memory_builder'
require_relative 'support/object_memory_image'
require_relative 'support/object_search_result'
require_relative 'support/played_frames'
require_relative 'support/random_pictures'
require_relative 'support/renderer_builder'
require_relative 'support/required_files'
require_relative 'support/rom_image'
require_relative 'support/screenless_bus'
require_relative 'support/shown_pixels'
require_relative 'support/simulated_gamepad'
require_relative 'support/simulated_keyboard'
require_relative 'support/sm83_case_data'
require_relative 'support/sm83_cases'
require_relative 'support/task_failure'
require_relative 'support/private_session_bus'
require_relative 'support/ruled_window'
require_relative 'support/test_roms'
require_relative 'support/screen_of_digits'
require_relative 'support/video_memory_image'
require_relative 'support/object_line_image'
require_relative 'support/written_text'
require_relative 'support/colour_object_line_image'
require_relative 'support/colour_mixer_builder'

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = '.rspec_status'

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  # Examples tagged with `test_rom:` or `local_rom:` are pending when the files they declare are not there.
  RequiredFiles.new(tag: :test_rom, requirement: TestRoms.requirement).install(config)
  RequiredFiles.new(tag: :local_rom, requirement: LocalRoms::Requirement.new).install(config)

  config.include(AllocationFreeCode)
  config.include(ShownPixels, :window)
  config.include(Sm83Cases)
  config.include(TaskFailure, type: :task)

  # Examples tagged `slow: true` run a test ROM for seconds; they run only with SLOW=1, which one of CI's jobs sets.
  config.filter_run_excluding(slow: true) unless ENV['SLOW'] == '1'

  # Examples tagged `:window` open a window, though a hidden one, and need a display; they run only with WINDOW=1.
  config.filter_run_excluding(window: true) unless ENV['WINDOW'] == '1'

  # CI has the daemon, so there its absence is a failure.
  config.before(:example, :session_bus) do
    skip("there is no #{PrivateSessionBus::DAEMON}") unless PrivateSessionBus.available? || ENV.has_key?('CI')
  end

  # Whoever asks for these examples and gets none has the wrong tag, and must not see green.
  config.fail_if_no_examples = true if ENV.values_at('SLOW', 'WINDOW').include?('1')

  config.expect_with :rspec do |expectations|
    expectations.syntax = :expect
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.order = :random
  Kernel.srand config.seed
end
