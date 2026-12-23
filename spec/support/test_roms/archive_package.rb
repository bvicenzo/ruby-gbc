# frozen_string_literal: true

require 'digest'

module TestRoms
  # A package that comes as one ZIP archive and is unpacked. The bytes of an archive may change while its files stay the
  # same, so the manifest pins the files: `digest` is the digest of their Checksums. That list is kept beside the files,
  # which lets a spec check the one file it uses.
  #
  # `folder` is where the files go under the test ROM directory, and `archive_root` the folder of the archive they come
  # from. Both end in `/`, or are empty for the top.
  ArchivePackage = Data.define(:name, :group, :folder, :archive_root, :urls, :digest) do
    # The list kept by the last fetch, or nil when there is none or it is not the pinned one.
    def checksums_in(directory)
      list_file_path = File.join(directory, list_path)
      return unless File.file?(list_file_path)

      list = File.read(list_file_path)
      Checksums.parse(list) if Digest::SHA256.hexdigest(list) == digest
    end

    # Yields the path and the content of every file that is missing or damaged, and then of the list. Nothing is yielded
    # before the whole archive is verified.
    def each_missing_file(directory, sources)
      return if checksums_in(directory)&.damaged_paths(directory)&.empty?

      files = sources.deliver(name, urls) { |content| pinned_files(content) }
      checksums = Checksums.of(files)

      checksums.damaged_paths(directory).each { |path| yield path, files.fetch(path) }
      yield list_path, checksums.to_s
    end

    private

    def list_path = ".checksums/#{name}.sha256"

    def pinned_files(content)
      files = ZipArchive.new(content, root: archive_root).files.transform_keys { |path| "#{folder}#{path}" }
      found_digest = Checksums.of(files).digest
      return files if found_digest == digest

      raise InvalidContentError, "its files have the digest #{found_digest}, not #{digest}"
    end
  end
end
