# frozen_string_literal: true

require 'yaml'

module TestRoms
  # Two packages with the same name or folder would overwrite each other's files.
  class DuplicatePackageError < StandardError; end

  # A group of packages the manifest does not have.
  class UnknownGroupError < StandardError; end

  # The packages the suite uses, each pinned at a version and verified by checksum (spec/fixtures/test_roms.yml).
  Manifest = Data.define(:packages) do
    def self.load(file_path)
      packages = YAML
        .safe_load_file(file_path)
        .fetch('packages')
        .map { |attributes| package(**attributes.transform_keys(&:to_sym)) }
      reject_duplicates(packages.map(&:name))
      reject_duplicates(packages.map(&:folder))

      new(packages:)
    end

    def self.package(kind:, **attributes)
      { 'archive' => ArchivePackage, 'files' => FilePackage }.fetch(kind).new(**attributes)
    end
    private_class_method :package

    def self.reject_duplicates(values)
      duplicate = values.detect { |value| values.count(value) > 1 }
      raise DuplicatePackageError, "More than one package has #{duplicate.inspect}" if duplicate
    end
    private_class_method :reject_duplicates

    # The packages of a group, or all of them without one.
    def packages_in(group)
      return packages unless group

      packages_of_group = packages.select { |package| package.group == group }
      return packages_of_group if packages_of_group.any?

      raise UnknownGroupError, "#{group} is not a group of packages: use #{packages.map(&:group).uniq.join(', ')}"
    end
  end
end
