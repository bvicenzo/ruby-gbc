# frozen_string_literal: true

# The bus of a whole console with the LCD off, for the specs that move bytes by hand: the PPU never takes video RAM or
# OAM away. The cartridge has RAM and no mapper.
module ScreenlessBus
  ROM_AND_RAM = 0x08
  LCD_CONTROL = Ruby::Gbc::Ppu::LCD_CONTROL

  # `model` is the console, the original if nobody says. `contents` has lists of bytes by the address where each starts,
  # in any memory but ROM. `rom` has them for ROM, after the header.
  def self.with(contents, rom: {}, model: Ruby::Gbc::Dmg)
    replaced_bytes = rom.flat_map { |start, bytes| bytes.each_with_index.map { |byte, place| [start + place, byte] } }
    image = RomImage.build(type: ROM_AND_RAM, replaced_bytes: replaced_bytes.to_h)
    bus = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image), model:).bus

    bus.write(LCD_CONTROL, 0)
    contents.each { |start, bytes| bytes.each_with_index { |byte, place| bus.write(start + place, byte) } }

    bus
  end

  # The same with empty memories, and its clock at 0, for the specs that count dots from the start of a frame.
  def self.at_dot_zero(model:) = with({}, model:).tap { |bus| bus.skip(-bus.elapsed_dots) }
end
