# frozen_string_literal: true

module Ruby
  module Gbc
    class CommandLine
      # A ROM, and how somebody wants it to be played: on which console, with which colours and which boot ROM. It reads
      # each file only when it is asked for something that needs it.
      class Game
        # The game has its own colours, or the console has none.
        class NoPaletteToChoose < Gbc::Error; end

        attr_reader :rom_path

        # `boot_rom_path` is false when somebody asked for none, and nil when nobody said anything. Then a new
        # `boot_rom_folder` is asked for one, with `find(model)`.
        def initialize(rom_path, model_name:, palette_name:, boot_rom_path:, boot_rom_folder:)
          @rom_path = rom_path
          @model_name = model_name
          @palette_name = palette_name
          @boot_rom_path = boot_rom_path
          @boot_rom_folder = boot_rom_folder
        end

        # A palette for a game that can have one. With `palette_name`, a game that cannot is a mistake, and with this it
        # plays as it is. Gives the Game itself.
        def prefer_palette(name)
          @preferred_palette_name = name
          self
        end

        # Raises a Gbc::Error, or Ruby's own SystemCallError.
        def cartridge = @cartridge ||= Cartridge::Loader.from_file(@rom_path)

        def model = @model ||= Models.choose(cartridge.header, @model_name)

        # What makes the same ROM look different: the console, and the palette that was asked for.
        def way_to_play = [model.name[/\w+\z/], palette_name].compact.join('-')

        # A new one, just turned on. Raises what `cartridge` raises, NoPaletteToChoose and BootRom::InvalidImage.
        def console = Console.new(cartridge:, model:, colours: palettes, boot_rom:)

        private

        def boot_rom
          path = @boot_rom_path.nil? ? @boot_rom_folder.new.find(model) : @boot_rom_path

          BootRom.from_file(path, model) if path
        end

        def takes_palettes? = model == Cgb::NonCgbMode

        def palette_name = @palette_name || (@preferred_palette_name if takes_palettes?)

        def palettes
          return unless palette_name
          return Cgb::CompatibilityPalettes.named(palette_name) if takes_palettes?

          raise NoPaletteToChoose, 'only a game of the original has palettes to choose, and only with --model cgb'
        end
      end
    end
  end
end
