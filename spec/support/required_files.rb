# frozen_string_literal: true

# Lets a spec declare, under a tag, the files it needs and that may not be there. One path or a list of them goes on a
# group, a nested group or an example, and an example needs every file declared on it and on the groups around it:
#
#   RSpec.describe Ruby::Gbc::Cpu do
#     context 'when it runs the cases of NOP', test_rom: 'sm83/00.json' do
#       it { expect(File.size(test_rom_path('sm83/00.json'))).to be_positive }
#     end
#   end
#
# A group whose files are missing is pending before its own hooks run, with a reason that says what to do; so is an
# example. The helper `<tag>_path` gives the path of a declared file, in examples and in hooks of the group.
class RequiredFiles
  # The path of a file was asked for without declaring it, so nothing checked that the file is there.
  class UndeclaredFileError < StandardError; end

  # `requirement` says which files are missing (`skip_reason`) and where a file is (`path_of`).
  def initialize(tag:, requirement:)
    @tag = tag
    @requirement = requirement
  end

  def install(config)
    required_files = self

    config.include(path_helper, @tag)
    config.on_example_group_definition { |outermost_group| required_files.check_groups(outermost_group) }
    config.before(:example, @tag) do |example|
      reason = required_files.skip_reason(self.class, example)
      skip(reason) if reason
    end
  end

  # Puts a check ahead of the hooks of every group that needs files. A `before(:context, tag)` in the configuration would
  # not do: RSpec runs it only for the outermost group with the tag, so a file that only a nested group declares would
  # not be checked before the hooks of that group. RSpec announces the outermost group once its whole body is defined.
  def check_groups(outermost_group)
    required_files = self

    outermost_group.descendants.select { |group| group.metadata[@tag] }.each do |group|
      group.prepend_before(:context) do
        reason = required_files.skip_reason(group, nil)
        skip(reason) if reason
      end
    end
  end

  def skip_reason(group, example) = @requirement.skip_reason(declared_paths(group, example))

  def path_of(path, group, example)
    return @requirement.path_of(path) if declared_paths(group, example).include?(path)

    raise UndeclaredFileError, "#{path} is not declared with #{@tag}: on this example or its groups"
  end

  private

  def path_helper
    required_files = self
    helper_name = :"#{@tag}_path"

    Module.new do
      define_method(helper_name) { |path| required_files.path_of(path, self.class, RSpec.current_example) }
    end
  end

  # Metadata is inherited from the enclosing group, so each level adds its own declaration to the ones around it.
  def declared_paths(group, example)
    declarations = [example, *group.parent_groups].compact.filter_map { |level| level.metadata[@tag] }
    return declarations.flatten.uniq if declarations.all? { |declaration| paths?(declaration) }

    raise ArgumentError, "Declare the files: #{@tag}: 'path' or #{@tag}: ['path', ...]"
  end

  def paths?(declaration)
    paths = Array(declaration)

    paths.any? && paths.all?(String)
  end
end
