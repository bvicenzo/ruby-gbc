# frozen_string_literal: true

module Ruby
  module Gbc
    # The original Game Boy: what is particular to this model, of revision DMG-CPU C (docs/architecture.md, Boot and
    # revisions). The other models answer the same names, and `Console` takes any of them (docs/architecture.md,
    # Models).
    module Dmg
      # The boot ROM ends inside a VBlank, whose interrupt nobody answered: IF is $E1
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      INTERRUPTS_REQUESTED_AFTER_BOOT = InterruptController::VBLANK

      # The system counter when the console hands over to the game, right for
      # https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/boot_div-dmgABCmgb.s. TCAGBD 5.1 gives $ABCC,
      # one machine cycle more (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf). We take it to
      # count from after the fetch of the first instruction, which here still has to come.
      SYSTEM_COUNTER_AFTER_BOOT = 0xABC8

      # Where the picture is when the console hands over to the game.
      #
      # - The position is near the end of VBlank, in the line 153. It is the only one that suits the 44 ROMs of
      #   GBMicrotest that measure it, named `poweron_ly`, `poweron_stat`, `poweron_oam` and `poweron_vram`
      #   (https://github.com/aappleby/GBMicrotest).
      # - The registers that are not 0 are in https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers. The
      #   boot ROM does not write the palettes of the objects, which have no fixed value there; GBMicrotest's
      #   `poweron_obp0_000` and `poweron_obp1_000` expect $FF.
      PICTURE_AFTER_BOOT = Ppu::State.new(
        position: (Ppu::FrameTiming::LAST_LINE * Ppu::FrameTiming::DOTS_PER_LINE) + 396,
        registers: {
          Ppu::LCD_CONTROL => 0x91,
          Ppu::BACKGROUND_PALETTE => 0xFC,
          Ppu::FIRST_OBJECT_PALETTE => 0xFF,
          Ppu::SECOND_OBJECT_PALETTE => 0xFF
        }.freeze
      )

      # What $FF46, the register of the OAM DMA, reads then
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      OAM_DMA_PAGE_AFTER_BOOT = 0xFF

      # The two banks of work RAM never change places (https://gbdev.io/pandocs/Memory_Map.html).
      WORK_RAM_BANKS = 2
      VIDEO_MEMORY_BANKS = 1

      # In bytes (https://gbdev.io/pandocs/Power_Up_Sequence.html).
      BOOT_ROM_SIZE = 0x100

      # A CPU at rest looks at the interrupts in the middle of each machine cycle, and not at its end
      # (docs/architecture.md, Clock model).
      DOTS_UNTIL_LOOK_AT_REST = 2
      # The bits of SC (https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html).
      SERIAL_CONTROL_BITS = Serial::TRANSFER_ENABLE | Serial::CLOCK_SELECT
      SERIAL_CONTROL_AFTER_BOOT = 0

      # The boot ROM leaves both groups of buttons selected, so JOYP is $CF
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      JOYPAD_SELECTION_AFTER_BOOT = 0

      # What the addresses after OAM give while nobody else uses it
      # (https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range).
      AREA_AFTER_OBJECT_MEMORY = Array.new(Ppu::ObjectMemory::AREA_AFTER_SIZE, 0x00).freeze

      # The four shades of the screen, from white to black, as the 15-bit colours of the frame buffer. Each step is a
      # third of the 31 that a channel of 5 bits holds, and the three channels are equal, so they are neutral greys.
      # Whoever creates the console may give others.
      GREY_SHADES = [31, 21, 10, 0].map { |level| level * 0b00001_00001_00001 }.freeze

      # What the boot ROM writes to the sound, in its order (https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM),
      # with the period of the second of its two notes. They leave the registers of
      # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers.
      SOUND_REGISTERS_AFTER_BOOT = {
        Apu::MASTER => 0x80,
        Apu::FIRST_LENGTH => 0x80,
        Apu::FIRST_ENVELOPE => 0xF3,
        Apu::PANNING => 0xF3,
        Apu::VOLUME => 0x77,
        Apu::FIRST_PERIOD_LOW => 0xC1,
        Apu::FIRST_CONTROL => 0x87
      }.freeze

      # Where the sound is then. No document says it.
      #
      # - The sequencer: the boot ROM turns the sound on right after it clears the 8192 bytes of video RAM, with 28 dots
      #   for each. A step lasts 8192 dots, so that is after 28 of them. The system counter says that the steps up to
      #   the end are 5 more than a multiple of 8. So the sound took 1 more than a multiple of 8, and the next is the
      #   step 1.
      # - The wave: these are the only numbers with which the ROMs `ch1_init_pos_1` to `_8` of Gambatte all pass.
      SOUND_POSITION_AFTER_BOOT = { sequencer_step: 1, wave_step: 2, dots_to_wave_step: 28 }.freeze

      # What the boot ROM leaves in video RAM, for the bytes of a ROM.
      def self.video_memory_after_boot(cartridge) = BootLogo.video_bytes(cartridge.rom)

      # `shades` has the colours of white, light grey, dark grey and black, or is nil for neutral greys.
      def self.picture(_header, shades) = Ppu::Picture.new(shades: shades || GREY_SHADES)

      # Draws the picture that is in the two memories.
      def self.renderer(video_bytes:, object_bytes:, picture:)
        object_line = Ppu::ObjectLine.new

        Ppu::Renderer.new(
          queue: Ppu::PixelQueue.new(Ppu::BackgroundFetcher.new(video_bytes)),
          object_search: Ppu::ObjectSearch.new(object_bytes),
          object_reader: Ppu::ObjectReader.new(video_bytes:, object_bytes:, line: object_line),
          window: Ppu::WindowPosition.new,
          mixer: Ppu::PixelMixer.new(picture:, object_line:)
        )
      end

      def self.frame_timing(**) = Ppu::FrameTiming.new(**)

      def self.stat_interrupt(**) = Ppu::StatInterrupt.new(**)

      # Its CPU has only one speed.
      def self.speed_switch(**) = Cpu::NoSpeedSwitch.new

      # Nobody copies to video RAM for its CPU.
      def self.video_dma(**) = Cpu::NoVideoDma.new

      def self.oam_dma(**) = OamDma.new(page: OAM_DMA_PAGE_AFTER_BOOT, **)

      # The devices of the I/O registers that only this model has, by address: none.
      def self.own_registers(**) = {}

      def self.sound_after_boot(clock:, system_counter:)
        Apu
          .new(clock:, system_counter:, registers: SOUND_REGISTERS_AFTER_BOOT)
          .tap { |apu| apu.go_on_from(**SOUND_POSITION_AFTER_BOOT) }
      end

      # With the power of the sound off.
      def self.sound_when_turned_on(clock:, system_counter:) = Apu.new(clock:, system_counter:, registers: {})

      # The model that runs the boot ROM: this one.
      def self.when_turned_on = self

      # The registers that only the boot ROM can use: none.
      def self.boot_registers = {}

      # The model that runs the game, by what the boot ROM left in those registers. This console has only one mode.
      def self.mode_chosen_in(_boot_registers) = self

      # What the boot ROM leaves in the CPU when it hands over to the game
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column DMG).
      def self.registers_after_boot(header)
        Cpu::Registers.new(
          accumulator: 0x01,
          flags: flags_after_boot(header.checksum),
          register_b: 0x00,
          register_c: 0x13,
          register_d: 0x00,
          register_e: 0xD8,
          register_h: 0x01,
          register_l: 0x4D,
          stack_pointer: 0xFFFE,
          program_counter: 0x0100
        )
      end

      # The last sum of the boot ROM adds the checksum to what makes it $00, or the console would not start the game
      # (https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM, $00F9). So it carries out of the low 4 bits when the
      # checksum has any of them on, and out of the byte when it has any bit on.
      def self.flags_after_boot(checksum)
        flags = Cpu::Flags.new
        flags.zero = true
        flags.half_carry = checksum.anybits?(Bits::LOW_NIBBLE_MASK)
        flags.carry = checksum.positive?

        flags.to_byte
      end
      private_class_method :flags_after_boot
    end
  end
end
