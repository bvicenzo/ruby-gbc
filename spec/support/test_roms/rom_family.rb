# frozen_string_literal: true

module TestRoms
  # The ROMs of a suite whose names start alike, for the suites that have hundreds of very small ones. A spec looks at
  # how many there are too, so that a pattern that finds nothing does not pass.
  class RomFamily
    # Half a second of the console. The longest ROM of GBMicrotest takes 23 frames.
    LIMIT_IN_FRAMES = 30

    def initialize(*patterns, directory: DIRECTORY, limit_in_frames: LIMIT_IN_FRAMES)
      @paths = Dir.glob(patterns, base: directory).map { |path| File.join(directory, path) }
      @limit_in_frames = limit_in_frames
    end

    def size = @paths.size

    # What the ROMs that did not pass said, by their names.
    def failures
      results = @paths.to_h { |path| [File.basename(path, '.gb'), result_of(path)] }

      results.reject { |_name, result| result.passed? }.transform_values(&:details)
    end

    private

    def result_of(path) = RomRun.from_file(path, limit_in_frames: @limit_in_frames).result
  end
end
