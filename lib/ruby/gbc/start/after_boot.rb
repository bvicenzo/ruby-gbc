# frozen_string_literal: true

module Ruby
  module Gbc
    module Start
      # The console hands over to the game, with everything as its boot ROM leaves it. The model has that state
      # (docs/architecture.md, Boot and revisions).
      class AfterBoot
        attr_reader :model

        def initialize(model, cartridge)
          @model = model
          @cartridge = cartridge
        end

        def registers = @model.registers_after_boot(@cartridge.header)

        def interrupts_requested = @model::INTERRUPTS_REQUESTED_AFTER_BOOT

        def system_counter = @model::SYSTEM_COUNTER_AFTER_BOOT

        def joypad_selection = @model::JOYPAD_SELECTION_AFTER_BOOT

        def picture = @model::PICTURE_AFTER_BOOT

        def video_memory = @model.video_memory_after_boot(@cartridge)

        def sound(...) = @model.sound_after_boot(...)
      end
    end
  end
end
