# frozen_string_literal: true

module Ruby
  module Gbc
    # The PPU, the part that draws the picture: its registers, its two memories, and the time of its routine
    # (https://gbdev.io/pandocs/Rendering.html). It does nothing at each dot. When a program asks where it is, it
    # computes that from the clock; it has a `deadline`, the next time that it has something to request; and the
    # renderer draws only when a write is about to change the picture, when the frame ends, or when somebody has to know
    # whether a line is over.
    class Ppu
      # https://gbdev.io/pandocs/LCDC.html
      LCD_CONTROL = 0xFF40
      # https://gbdev.io/pandocs/STAT.html
      STATUS = 0xFF41
      LINE = 0xFF44
      LINE_COMPARE = 0xFF45
      # https://gbdev.io/pandocs/Scrolling.html
      SCROLL_Y = 0xFF42
      SCROLL_X = 0xFF43
      # https://gbdev.io/pandocs/Window.html
      WINDOW_Y = 0xFF4A
      WINDOW_X = 0xFF4B
      # $FF46, among all these, is that of the OAM DMA, which is another device.
      FIRST_REGISTER = 0xFF40
      LAST_REGISTER = 0xFF4B
      OAM_DMA = 0xFF46
      # https://gbdev.io/pandocs/Palettes.html: that of the background, and the two of the objects.
      BACKGROUND_PALETTE = 0xFF47
      FIRST_OBJECT_PALETTE = 0xFF48
      SECOND_OBJECT_PALETTE = 0xFF49
      # What the renderer has to know when it changes.
      PICTURE_REGISTERS = [
        LCD_CONTROL,
        SCROLL_Y,
        SCROLL_X,
        BACKGROUND_PALETTE,
        FIRST_OBJECT_PALETTE,
        SECOND_OBJECT_PALETTE,
        WINDOW_Y,
        WINDOW_X
      ].freeze
      ADDRESSES = ([*FIRST_REGISTER..LAST_REGISTER] - [OAM_DMA]).freeze

      # The bit of LCDC that turns the screen and the PPU on.
      LCD_ENABLE = Bits::BIT_7

      # Where a PPU starts: `position` is where the frame is, in dots from the start of line 0, and `registers` has the
      # values that are not 0, by address.
      State = Data.define(:position, :registers)
      START_OF_FRAME = State.new(position: 0, registers: { LCD_CONTROL => LCD_ENABLE }.freeze)

      # The next time that the PPU has something to do, in dots of the clock. There is always one.
      attr_reader :deadline

      # How many frames have ended: at each VBlank, or, with the LCD off, when the time of one passes.
      attr_reader :frames

      attr_reader :video_memory, :object_memory

      # For the registers that not every model has.
      attr_reader :renderer, :timing, :stat

      # `clock` answers `elapsed_dots`. `picture` is what it draws in. `state` is where the PPU is when the clock starts,
      # and `model` builds the parts that are not the same in every console.
      def initialize(clock:, interrupts:, picture:, state: START_OF_FRAME, model: Dmg)
        @clock = clock
        @interrupts = interrupts
        @registers = Array.new(LAST_REGISTER - FIRST_REGISTER + 1, 0)
        state.registers.each { |address, value| @registers[address - FIRST_REGISTER] = value }
        @picture = picture
        build_parts(state.position, model)
        start_drawing
        @frames = 0
        @last_frame_end = clock.elapsed_dots
        wait_for_vblank(clock.elapsed_dots)
        start_with_lcd_off unless @registers[LCD_CONTROL - FIRST_REGISTER].anybits?(LCD_ENABLE)
      end

      def frame_buffer = @picture.frame_buffer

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
        # The picture first: what this draws may not go past the dot in which the value counts.
        change_picture(address, value)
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

      # From now on another model draws, in another picture, with the memories and the registers as they are. The frame is
      # drawn again from its start, because the renderer is new and knows nothing of its lines.
      def draw_with(model:, picture:)
        dot = @clock.elapsed_dots
        @picture = picture
        @renderer = model.renderer(video_bytes: @video_bytes, object_bytes: @object_bytes, picture:)
        [@timing, @video_memory, @object_memory].each { |part| part.renderer = @renderer }
        tell_renderer_the_registers
        @renderer.start(dot - @timing.position(dot))
        @renderer.stop unless @timing.running?
      end

      private

      # The two memories start with zeros, so that runs are reproducible. On the hardware OAM is random
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html), and video RAM has what the boot ROM left.
      def build_parts(position, model)
        @video_bytes = Array.new(VideoMemory::SIZE * model::VIDEO_MEMORY_BANKS, 0)
        @object_bytes = Array.new(ObjectMemory::SIZE, 0)
        @renderer = model.renderer(video_bytes: @video_bytes, object_bytes: @object_bytes, picture: @picture)
        @timing = model.frame_timing(position:, renderer: @renderer)
        @stat = model.stat_interrupt(timing: @timing, interrupts: @interrupts)
        @video_memory = VideoMemory.new(bytes: @video_bytes, clock: @clock, timing: @timing, renderer: @renderer)
        area_after = model::AREA_AFTER_OBJECT_MEMORY
        @object_memory = ObjectMemory
          .new(bytes: @object_bytes, clock: @clock, timing: @timing, renderer: @renderer, area_after:)
      end

      # When the clock starts in the middle of a frame, the first to be drawn is the next.
      def start_drawing
        tell_renderer_the_registers
        @blank = false
        @renderer.start(@timing.next_dot_at(0, after: @clock.elapsed_dots - 1))
      end

      def tell_renderer_the_registers
        PICTURE_REGISTERS.each { |address| change_picture(address, @registers[address - FIRST_REGISTER]) }
      end

      # As when the console is turned on, before its boot ROM turns the LCD on.
      def start_with_lcd_off
        turn_off
        find_deadline
      end

      # The renderer knows what each of these changes, and from which dot on.
      def change_picture(address, value)
        dot = @clock.elapsed_dots

        case address
        when LCD_CONTROL then @renderer.change_control(dot, value)
        when BACKGROUND_PALETTE then @renderer.change_background_palette(dot, value)
        when FIRST_OBJECT_PALETTE, SECOND_OBJECT_PALETTE
          @renderer.change_object_palette(dot, address - FIRST_OBJECT_PALETTE, value)
        else move_layer(address, dot, value)
        end
      end

      def move_layer(address, dot, value)
        case address
        when SCROLL_Y then @renderer.change_scroll_y(dot, value)
        when SCROLL_X then @renderer.change_scroll_x(dot, value)
        when WINDOW_Y then @renderer.change_window_y(dot, value)
        when WINDOW_X then @renderer.change_window_x(dot, value)
        end
      end

      def write_lcd_control(value)
        was_running = @timing.running?
        @registers[LCD_CONTROL - FIRST_REGISTER] = value
        runs = (value & LCD_ENABLE) != 0 # glossary: flag-set

        turn_on if runs && !was_running
        turn_off if was_running && !runs
      end

      # The screen stays blank in the first frame. It is drawn all the same, because its lines take the same time
      # (https://gbdev.io/pandocs/LCDC.html#lcdc7--lcd-enable).
      def turn_on
        dot = @clock.elapsed_dots
        @timing.start(dot)
        @renderer.start_with_lcd(dot - FrameTiming::LINE_SETTLED)
        @stat.lcd_started(dot)
        wait_for_vblank(dot)
      end

      # From now on a frame ends when the time of one passes.
      def turn_off
        dot = @clock.elapsed_dots
        @stat.lcd_stopped(dot)
        @timing.stop
        @renderer.stop
        @blank = true
        @frame_end = [@last_frame_end + FrameTiming::DOTS_PER_FRAME, dot].max
      end

      def end_frame
        @frames += 1
        complete_picture
        @last_frame_end = @frame_end
        @interrupts.request(InterruptController::VBLANK) if @timing.running?
        @frame_end += FrameTiming::DOTS_PER_FRAME
      end

      def complete_picture
        @renderer.catch_up(@frame_end)
        @blank ? @picture.complete_blank : @picture.complete
        @blank = !@timing.running?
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
require_relative 'ppu/window_position'
require_relative 'ppu/picture'
require_relative 'ppu/background_fetcher'
require_relative 'ppu/pixel_queue'
require_relative 'ppu/object_memory'
require_relative 'ppu/object_search'
require_relative 'ppu/object_line'
require_relative 'ppu/object_reader'
require_relative 'ppu/pixel_mixer'
require_relative 'ppu/line_drawer/leaps'
require_relative 'ppu/line_drawer'
require_relative 'ppu/renderer'
