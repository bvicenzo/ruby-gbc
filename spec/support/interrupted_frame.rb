# frozen_string_literal: true

# A frame of a whole console in which a spec uses the bus by hand, in the middle of a line. The background is white, and
# the tile 1 has only the colour number 1. The same table of objects is in OAM and at $C100, and $C200 has only zeros.
class InterruptedFrame
  TIMING = Ruby::Gbc::Ppu::FrameTiming
  # The console starts at the end of a VBlank. The frame is the second that starts after it.
  START = TIMING::DOTS_PER_FRAME - Ruby::Gbc::Dmg::PICTURE_AFTER_BOOT.position + TIMING::DOTS_PER_FRAME
  VBLANK = TIMING::VISIBLE_LINES * TIMING::DOTS_PER_LINE
  SHADES = [0, 1, 2, 3].freeze
  LCD_AND_OBJECTS_ON = 0b1001_0011
  PALETTE = 0b11_10_01_00

  attr_reader :bus

  # `objects` has the 4 bytes of each object by its number.
  def initialize(objects:)
    @console = Ruby::Gbc::Console.new(
      cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build),
      colours: SHADES
    )
    @bus = @console.bus
    @bus.idle_until(START - (TIMING::DOTS_PER_FRAME - VBLANK) + TIMING::DOTS_PER_LINE)
    @bus.write(Ruby::Gbc::Ppu::LCD_CONTROL, LCD_AND_OBJECTS_ON)
    @bus.write(Ruby::Gbc::Ppu::FIRST_OBJECT_PALETTE, PALETTE)
    fill_memories(objects)
  end

  def go_to(line:, dot:)
    @bus.idle_until(START + (line * TIMING::DOTS_PER_LINE) + dot)
  end

  # What the console does after each instruction: the devices say what they will request until the end of the next
  # machine cycle.
  def look_ahead
    @console.interrupts.catch_up_devices(@bus.elapsed_dots + Ruby::Gbc::Bus::DOTS_PER_MACHINE_CYCLE)
  end

  # Reading IF makes the PPU end the frame. Gives its picture.
  def finish
    @bus.idle_until(START + VBLANK + TIMING::LINE_SETTLED)
    @bus.read(Ruby::Gbc::InterruptController::INTERRUPT_FLAG)

    @console.frame_buffer
  end

  private

  def fill_memories(objects)
    VideoMemoryImage.tile(0xFF, 0x00).each_with_index { |byte, place| @bus.write(0x8010 + place, byte) }
    objects.each do |number, bytes|
      bytes.each_with_index do |byte, place|
        address = (number * bytes.size) + place
        @bus.write(0xFE00 + address, byte)
        @bus.write(0xC100 + address, byte)
      end
    end
  end
end
