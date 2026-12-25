# frozen_string_literal: true

module TestRoms
  # The ROMs of a suite whose names start alike, for the suites that have hundreds of very small ones. A spec looks at
  # how many there are too, so that a pattern that finds nothing does not pass.
  class RomFamily
    # Half a second of the console. The longest ROM of GBMicrotest takes 23 frames.
    LIMIT_IN_FRAMES = 30

    # `model_name` is one of the names of `Ruby::Gbc::Models`, for the ROMs that say their answer.
    def initialize(
      *patterns,
      directory: DIRECTORY,
      limit_in_frames: LIMIT_IN_FRAMES,
      model_name: Ruby::Gbc::Models::DMG
    )
      names = Dir.glob(patterns, base: directory)
      @paths = names.to_h { |name| [name.delete_suffix(File.extname(name)), File.join(directory, name)] }
      @limit_in_frames = limit_in_frames
      @model_name = model_name
    end

    def size = @paths.size

    # What the ROMs that did not pass said, by their paths with no extension.
    def failures
      results = @paths.transform_values { |path| result_of(path) }

      results.reject { |_name, result| result.passed? }.transform_values(&:details)
    end

    # How the screens that are not as expected differ from their pictures, by the paths of the ROMs.
    def picture_differences
      @paths.transform_values { |path| PictureComparison.of(path).difference }.compact
    end

    # What the console shows in the ROMs of Gambatte that do not show what their names say, by the paths of the ROMs.
    def wrong_answers
      runs = @paths.transform_values { |path| GambatteRun.new(path, model_name: @model_name) }

      runs.reject { |_name, run| run.passed? }.transform_values(&:shown)
    end

    private

    def result_of(path) = RomRun.from_file(path, limit_in_frames: @limit_in_frames, model_name: @model_name).result
  end
end
