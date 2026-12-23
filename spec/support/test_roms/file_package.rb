# frozen_string_literal: true

require 'digest'

module TestRoms
  # A package of files that are kept as they come, each pinned by its own checksum: `files` is a hash of file name to
  # SHA-256. `folder`, which ends in `/`, is where they go under the test ROM directory.
  FilePackage = Data.define(:name, :group, :folder, :base_urls, :files) do
    # The manifest itself lists the files, so the list does not depend on what was fetched.
    def checksums_in(_directory) = Checksums.new(checksum_by_path: files.transform_keys { |name| "#{folder}#{name}" })

    # Yields the path and the content of every file that is missing or damaged, as soon as it is downloaded and verified.
    def each_missing_file(directory, sources)
      checksums_in(directory).damaged_paths(directory).each do |path|
        file_name = path.delete_prefix(folder)
        urls = base_urls.map { |base_url| "#{base_url}/#{file_name}" }

        yield path, sources.deliver(path, urls) { |content| pinned_content(content, files.fetch(file_name)) }
      end
    end

    private

    def pinned_content(content, checksum)
      found_checksum = Digest::SHA256.hexdigest(content)
      return content if found_checksum == checksum

      raise InvalidContentError, "it has the checksum #{found_checksum}, not #{checksum}"
    end
  end
end
