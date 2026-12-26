# frozen_string_literal: true

source 'https://rubygems.org'

# Specify your gem's dependencies in ruby-gbc.gemspec
gemspec

# The window. The core never loads them.
group :frontends do
  gem 'raylib-bindings', '~> 0.8.5', require: false
  # For the monitor to stay on, on GNOME, KDE and others.
  gem 'ruby-dbus', '~> 0.25.0', require: false
end

group :development, :test do
  gem 'chunky_png', '~> 1.4', require: false
  gem 'irb'
  gem 'rake', '>= 13.0'
  gem 'rspec', '~> 3.13'
  gem 'rubocop', require: false
  gem 'rubocop-rake', require: false
  gem 'rubocop-rspec', require: false
  gem 'rubocop-vicenzo', require: false
  gem 'rubyzip', '~> 3.0', require: false
  gem 'simplecov', require: false
  gem 'vernier', '~> 1.13', require: false
end
