# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'

# Stands in for Spinel, so that the specs of what fetches and runs it take no minutes and touch no network.
module TinySpinel
  # A compiler whose executables print how they were made, and then their arguments.
  COMPILER = <<~'SHELL'
    #!/bin/sh
    while [ "$1" != -o ]; do made="$made $1"; shift; done
    printf '#!/bin/sh\necho made with%s\necho "$@"\n' "$made" > "$2"
    chmod +x "$2"
  SHELL
  # One that finds a problem in every program.
  STRICT_COMPILER = "#!/bin/sh\necho 'spinel: 1 refusal, nothing written' >&2\nexit 1\n"

  # Makes a compiler whose executables print always the same.
  def self.compiler_of_programs_that_print(text)
    "#!/bin/sh\nprintf '#!/bin/sh\\necho #{text}\\n' > \"$3\"\nchmod +x \"$3\"\n"
  end

  # Makes a compiler during whose work somebody saves a file.
  def self.compiler_overtaken_by(source) = COMPILER.sub("\n", "\nsleep 0.02; touch #{source}; sleep 0.02\n")

  # The bytes of a release whose Makefile has one recipe, in the folder with the name given.
  def self.archive(name, recipe:)
    Dir.mktmpdir do |directory|
      FileUtils.mkdir(File.join(directory, name))
      File.write(File.join(directory, name, 'Makefile'), "all:\n\t#{recipe}\n")
      bytes, = Open3.capture2('tar', '--create', '--xz', '--directory', directory, name, binmode: true)
      bytes
    end
  end

  # Puts an executable file in a path.
  def self.install(path, script)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, script, perm: 0o755)
  end
end
