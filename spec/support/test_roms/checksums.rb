# frozen_string_literal: true

require 'digest'

module TestRoms
  # A line of a checksum list is not "<SHA-256>  <path>".
  class MalformedListError < StandardError; end

  # The list of a package's files: the SHA-256 of each one by its path under the test ROM directory. Written down, it is
  # the text `sha256sum --check` reads, sorted by path, so the same files always give the same text and one checksum of
  # that text, the digest, stands for all of them.
  Checksums = Data.define(:checksum_by_path) do
    # The list of the given files, a hash of path to content.
    def self.of(files) = new(checksum_by_path: files.transform_values { |content| Digest::SHA256.hexdigest(content) })

    def self.parse(list)
      checksum_by_path = list.each_line(chomp: true).to_h do |line|
        checksum, path = line.match(/\A([0-9a-f]{64})  (.+)\z/)&.captures
        raise MalformedListError, "Not a checksum and a path: #{line.inspect}" unless checksum

        [path, checksum]
      end

      new(checksum_by_path:)
    end

    def to_s = checksum_by_path.sort.map { |path, checksum| "#{checksum}  #{path}\n" }.join

    def digest = Digest::SHA256.hexdigest(to_s)

    def listed?(path) = checksum_by_path.has_key?(path)

    # The paths whose file is missing from the directory or differs from the listed one.
    def damaged_paths(directory) = checksum_by_path.keys.reject { |path| intact?(path, directory) }

    def intact?(path, directory)
      file_path = File.join(directory, path)

      File.file?(file_path) && Digest::SHA256.file(file_path).hexdigest == checksum_by_path.fetch(path)
    end
  end
end
