# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The Color with a game of the original. Most of what it has more is out of reach
      # (https://gbdev.io/pandocs/CGB_Registers.html#unlocking-enhancements--compatibility-mode), but it is still
      # another console, and gives them colours.
      module NonCgbMode
        include Hardware

        # TCAGBD 5.1 gives $267C (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf). Mooneye's
        # `boot_div-cgbABCDE` wants one machine cycle less than what the other models would make of it
        # (https://github.com/Gekkio/mooneye-test-suite/blob/main/misc/boot_div-cgbABCDE.s).
        SYSTEM_COUNTER_AFTER_BOOT = 0x2674

        # Nothing measures it, so we take the position of CGB Mode, and what the system counter goes on more until here.
        PICTURE_AFTER_BOOT = Ppu::State.new(
          position: Cgb::PICTURE_AFTER_BOOT.position + SYSTEM_COUNTER_AFTER_BOOT - Cgb::SYSTEM_COUNTER_AFTER_BOOT,
          registers: PICTURE_REGISTERS_AFTER_BOOT
        )

        # The indexes that the boot ROM leaves after it writes the palettes of the game. Mooneye's `boot_hwio-C` reads
        # them (https://github.com/Gekkio/mooneye-test-suite/blob/main/misc/boot_hwio-C.s). The registers of the colours
        # themselves read $FF, and writes do nothing to them, as in SameBoy
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c; plans/27-dmg-games-on-cgb.md, decision 5).
        BACKGROUND_COLOUR_INDEX_AFTER_BOOT = 0xC8
        OBJECT_COLOUR_INDEX_AFTER_BOOT = 0xD0

        SERIAL_CONTROL_BITS = Dmg::SERIAL_CONTROL_BITS
        SERIAL_CONTROL_AFTER_BOOT = Dmg::SERIAL_CONTROL_AFTER_BOOT

        # The checksums of the titles of the games that move the logo by themselves. For them the boot ROM puts it on the
        # screen again, at the end, and leaves other numbers in H and L
        # (https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes).
        TITLES_THAT_USE_THE_LOGO = [0x43, 0x58].freeze

        def self.uses_the_logo?(header)
          header.by_nintendo? && TITLES_THAT_USE_THE_LOGO.include?(header.title_checksum)
        end
        private_class_method :uses_the_logo?

        # What the boot ROM leaves in the CPU (https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column
        # CGB (DMG mode)). In the games of Nintendo B has the checksum of the title.
        def self.registers_after_boot(header)
          register_h, register_l = uses_the_logo?(header) ? [0x99, 0x1A] : [0x00, 0x7C]

          Cpu::Registers.new(
            accumulator: 0x11,
            flags: 0x80,
            register_b: header.by_nintendo? ? header.title_checksum : 0x00,
            register_c: 0x00,
            register_d: 0x00,
            register_e: 0x08,
            register_h:,
            register_l:,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        end

        # The tiles of the logo and of the ® are still there: Mealybug's pictures of these ROMs show the ®
        # (https://github.com/mattcurrie/mealybug-tearoom-tests).
        def self.video_memory_after_boot(cartridge)
          return Dmg::BootLogo.video_bytes(cartridge.rom) if uses_the_logo?(cartridge.header)

          Dmg::BootLogo.tiles(cartridge.rom)
        end

        # `palettes` are CompatibilityPalettes, or nil for those that the boot ROM chooses for the game. With the LCD off
        # the screen is white, whatever they are (GB_display_vblank in
        # https://github.com/LIJI32/SameBoy/blob/master/Core/display.c).
        def self.picture(header, palettes)
          palettes ||= CompatibilityPalettes.for(header)
          object_shades = [palettes.first_objects, palettes.second_objects]

          Ppu::Picture.new(shades: palettes.background, object_shades:, blank: Cgb::WHITE)
        end

        # The palettes that the boot ROM of the Color left for the game, for the registers of `Cgb`, by address: the first
        # of the background, and the first two of the objects
        # (https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes).
        def self.palettes_in(registers)
          objects = registers.fetch(OBJECT_COLOUR)
          background = registers.fetch(BACKGROUND_COLOUR).palette(0)

          CompatibilityPalettes.new(first_objects: objects.palette(0), second_objects: objects.palette(1), background:)
        end

        # The moments are those of the Color, and the rules those of the DMG
        # (https://gbdev.io/pandocs/CGB_Registers.html#unlocking-enhancements--compatibility-mode). No tile has
        # attributes, because no game reaches the second bank, and the boot ROM leaves only zeros there.
        def self.renderer(video_bytes:, object_bytes:, picture:)
          fetcher = BackgroundFetcher.new(video_bytes)
          object_line = Ppu::ObjectLine.new

          Renderer.new(
            queue: PixelQueue.new(fetcher),
            object_search: Ppu::ObjectSearch.new(object_bytes),
            object_reader: ObjectReader.new(video_bytes:, object_bytes:, line: object_line, fetcher:),
            window: WindowPosition.new,
            mixer: Ppu::PixelMixer.new(picture:, object_line:)
          )
        end

        def self.frame_timing(...) = Cgb.frame_timing(...)

        def self.stat_interrupt(...) = Cgb.stat_interrupt(...)

        # SPD is out of reach, so the speed is always the normal one.
        def self.speed_switch(**) = Cpu::NoSpeedSwitch.new

        # The registers of this DMA are out of reach too. The clock of the PPU may have had one while a boot ROM ran.
        def self.video_dma(ppu:, **) = ppu.timing.video_dma = Cpu::NoVideoDma.new

        def self.oam_dma(...) = Cgb.oam_dma(...)

        # The boot ROM runs in CGB Mode, and chooses this one at its end.
        def self.when_turned_on = Cgb

        def self.sound_after_boot(...) = Cgb.sound_after_boot(...)

        # VBK reads $FE, with no bank to choose, and the others that are missing read $FF, as any address with no
        # register (https://gbdev.io/pandocs/CGB_Registers.html#ff4f--vbk-cgb-mode-only-vram-bank).
        def self.own_registers(apu:, **)
          {
            VIDEO_MEMORY_BANK => Register.new(writable: 0, unused: 0xFE),
            BACKGROUND_COLOUR_INDEX => colour_index(BACKGROUND_COLOUR_INDEX_AFTER_BOOT),
            OBJECT_COLOUR_INDEX => colour_index(OBJECT_COLOUR_INDEX_AFTER_BOOT),
            **Hardware.sound_levels(apu),
            **UndocumentedRegisters.in_non_cgb_mode
          }
        end

        def self.colour_index(value)
          unused = PaletteMemory::UNUSED_INDEX_BIT

          Register.new(writable: Bits::BYTE_MASK & ~unused, unused:, value:)
        end
        private_class_method :colour_index
      end
    end
  end
end
