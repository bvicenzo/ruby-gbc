# frozen_string_literal: true

require_relative 'lib/ruby/gbc/version'

Gem::Specification.new do |spec|
  spec.name = 'ruby-gbc'
  spec.version = Ruby::Gbc::VERSION
  spec.authors = ['Bruno Vicenzo']
  spec.email = ['bruno@alumni.usp.br']

  spec.summary = 'A Game Boy and Game Boy Color emulator written in modern Ruby.'
  spec.description = <<~TEXT.tr("\n", ' ').strip
    A study project: an emulator of the original Game Boy and the Game Boy Color (SM83 CPU, PPU, APU and cartridge
    mappers) written in pure Ruby, used to learn the hardware and to find out how fast Ruby 4 can run it.
  TEXT
  spec.homepage = 'https://github.com/bvicenzo/ruby-gbc'
  spec.license = 'GPL-3.0-or-later'
  spec.required_ruby_version = '>= 4.1.0'
  spec.metadata['rubygems_mfa_required'] = 'true'

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  development_folders = %w[bin/ bench/ plans/ rakelib/ roms/ spec/ spinel/ .github/]
  development_files = %w[.gitignore .rspec .rubocop.yml CLAUDE.md Gemfile KICKOFF.md mise.toml]
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |listing|
    listing.readlines("\x0", chomp: true).reject do |file|
      (file == gemspec) || file.start_with?(*development_folders, *development_files)
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |file| File.basename(file) }
  spec.require_paths = ['lib']
end
