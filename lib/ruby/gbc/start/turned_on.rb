# frozen_string_literal: true

module Ruby
  module Gbc
    module Start
      # The console is turned on, and its boot ROM is about to run. No document says what the parts have then, so
      # everything is 0 and off, as in SameBoy (GB_reset_internal, https://github.com/LIJI32/SameBoy/blob/master/Core/gb.c),
      # where only the system counter is not, and starts at 8. No program can tell: the boot ROM does not look at it.
      # Only what no boot ROM writes has already what it will have after it: the palettes of the objects, here, and the
      # registers of the OAM DMA and of the serial port, which their parts take from the model.
      class TurnedOn
        UNWRITTEN_PICTURE_REGISTERS = [Ppu::FIRST_OBJECT_PALETTE, Ppu::SECOND_OBJECT_PALETTE].freeze

        attr_reader :model

        # The Color starts in CGB mode whatever the game is, and its boot ROM chooses the mode of the game.
        def initialize(game_model)
          @model = game_model.when_turned_on
        end

        def registers = Cpu::Registers.new

        def interrupts_requested = 0

        def system_counter = 0

        # A 0 selects, so both groups of buttons are, as in SameBoy.
        def joypad_selection = 0

        def picture
          registers = @model::PICTURE_AFTER_BOOT.registers.slice(*UNWRITTEN_PICTURE_REGISTERS)

          Ppu::State.new(position: 0, registers:)
        end

        def video_memory = []

        def sound(...) = @model.sound_when_turned_on(...)
      end
    end
  end
end
