# frozen_string_literal: true

module Ruby
  module Gbc
    # The PPU, the part that draws the picture, for now with no pixels: its registers, its two memories, and the time of
    # its routine (https://gbdev.io/pandocs/Rendering.html). It does nothing at each dot. When a program asks where it
    # is, it computes that from the clock; and it has a `deadline`, the next time that it has something to request.
    class Ppu
      # https://gbdev.io/pandocs/LCDC.html
      LCD_CONTROL = 0xFF40
      # https://gbdev.io/pandocs/STAT.html
      STATUS = 0xFF41
      LINE = 0xFF44
      LINE_COMPARE = 0xFF45
      # The scroll, the palettes and the position of the window only keep their values here. $FF46, between them, is
      # that of the OAM DMA, which is another device (plan 13).
      FIRST_REGISTER = 0xFF40
      LAST_REGISTER = 0xFF4B
      OAM_DMA = 0xFF46
      # https://gbdev.io/pandocs/Palettes.html: that of the background, and the two of the objects.
      BACKGROUND_PALETTE = 0xFF47
      OBJECT_PALETTES = [0xFF48, 0xFF49].freeze
      ADDRESSES = ([*FIRST_REGISTER..LAST_REGISTER] - [OAM_DMA]).freeze

      # The bit of LCDC that turns the screen and the PPU on.
      LCD_ENABLE = Bits::BIT_7

      # The next time that the PPU has something to do, in dots of the clock. There is always one.
      attr_reader :deadline

      # How many frames have ended: at each VBlank, or, with the LCD off, when the time of one passes.
      attr_reader :frames

      attr_reader :video_memory, :object_memory

      # `clock` answers `elapsed_dots`. `position` is where the frame is when the clock starts, in dots from the start of
      # line 0, and `registers` has the values that are not 0 then, by address.
      def initialize(clock:, interrupts:, position:, registers: { LCD_CONTROL => LCD_ENABLE })
        @clock = clock
        @interrupts = interrupts
        @registers = Array.new(LAST_REGISTER - FIRST_REGISTER + 1, 0)
        registers.each { |address, value| @registers[address - FIRST_REGISTER] = value }
        @timing = FrameTiming.new(position:)
        @stat = StatInterrupt.new(timing: @timing, interrupts:)
        @video_memory = VideoMemory.new(clock:, timing: @timing)
        @object_memory = ObjectMemory.new(clock:, timing: @timing)
        @frames = 0
        @last_frame_end = clock.elapsed_dots
        wait_for_vblank(clock.elapsed_dots)
      end

      # Where the PPU is does not depend on what it had to request, so reading it leaves everything as it is.
      def read(address)
        case address
        when LINE then @timing.line(@clock.elapsed_dots)
        when STATUS then @stat.read(@clock.elapsed_dots)
        when LINE_COMPARE then @stat.compared_line
        else @registers[address - FIRST_REGISTER]
        end
      end

      def write(address, value)
        catch_up

        case address
        when LCD_CONTROL then write_lcd_control(value)
        when STATUS then @stat.write(@clock.elapsed_dots, value)
        when LINE_COMPARE then @stat.compare_with(@clock.elapsed_dots, value)
        when LINE then return
        else return @registers[address - FIRST_REGISTER] = value
        end

        find_deadline
      end

      # Requests what had to be requested by some dot.
      def catch_up(dot = @clock.elapsed_dots)
        return if dot < @deadline

        @stat.catch_up(dot)
        end_frame while dot >= @frame_end
        find_deadline
      end

      private

      def write_lcd_control(value)
        was_running = @timing.running?
        @registers[LCD_CONTROL - FIRST_REGISTER] = value
        runs = (value & LCD_ENABLE) != 0 # glossary: flag-set

        turn_on if runs && !was_running
        turn_off if was_running && !runs
      end

      def turn_on
        dot = @clock.elapsed_dots
        @timing.start(dot)
        @stat.lcd_started(dot)
        wait_for_vblank(dot)
      end

      # From now on a frame ends when the time of one passes.
      def turn_off
        dot = @clock.elapsed_dots
        @stat.lcd_stopped(dot)
        @timing.stop
        @frame_end = [@last_frame_end + FrameTiming::DOTS_PER_FRAME, dot].max
      end

      def end_frame
        @frames += 1
        @last_frame_end = @frame_end
        @interrupts.request(InterruptController::VBLANK) if @timing.running?
        @frame_end += FrameTiming::DOTS_PER_FRAME
      end

      def wait_for_vblank(dot)
        own_dot = dot + StatInterrupt::DOTS_AHEAD
        @frame_end = @timing.next_dot_at(StatInterrupt::VBLANK_POSITION, after: own_dot) - StatInterrupt::DOTS_AHEAD
        find_deadline
      end

      def find_deadline
        @deadline = [@stat.deadline, @frame_end].min
        @interrupts.deadline_changed
      end
    end
  end
end

require_relative 'ppu/frame_timing'
require_relative 'ppu/stat_interrupt'
require_relative 'ppu/video_memory'
require_relative 'ppu/picture'
require_relative 'ppu/background_fetcher'
require_relative 'ppu/renderer'
require_relative 'ppu/object_memory'
