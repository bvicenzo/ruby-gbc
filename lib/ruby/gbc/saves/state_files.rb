# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # The files of the states of a game, one for each slot.
      class StateFiles
        SLOTS = 10

        # `directory` answers `state_path_for`, as `Directory` does.
        def initialize(directory:, rom_path:)
          @directory = directory
          @rom_path = rom_path
        end

        # Raises Ruby's own SystemCallError, and then the older state is still there.
        def write(slot, bytes) = AtomicFile.new(path_of(slot)).write(bytes)

        # The bytes, or nil when the slot is empty. Raises Ruby's own SystemCallError.
        def read(slot)
          File.binread(path_of(slot))
        rescue Errno::ENOENT
          nil
        end

        # The slots that have a state, in order.
        def written = SLOTS.times.select { |slot| File.file?(path_of(slot)) }

        # The slot that was written last, or nil when all are empty.
        def last_written = written.max_by { |slot| File.mtime(path_of(slot)) }

        private

        def path_of(slot) = @directory.state_path_for(@rom_path, slot)
      end
    end
  end
end
