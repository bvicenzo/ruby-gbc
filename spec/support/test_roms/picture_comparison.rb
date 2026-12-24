# frozen_string_literal: true

require 'chunky_png'
require 'fileutils'

module TestRoms
  # There is no picture to compare a ROM with.
  class PictureError < StandardError; end

  # Compares the screen that a test ROM leaves with the picture that its suite expects (docs/test-roms.md).
  class PictureComparison
    # The shades of the pictures, from white to black, as the notes of each suite give them, and their names. A frame
    # buffer has no exact equal for the two in the middle, so what is compared is the shade and not the colour
    # (docs/architecture.md, Frame buffer contract).
    SHADES = [0xFF, 0xAA, 0x55, 0x00].freeze
    SHADE_NAMES = ['white', 'light grey', 'dark grey', 'black'].freeze

    # What a suite adds to the name of a ROM for the picture of the DMG, the most specific first. In the last ones, the
    # picture is of any model.
    DMG_ENDINGS = %w[_dmg08 _dmg08_cgb04c _dmg_blob -dmg -dmg-cgb -cgb-dmg] + ['']

    # After how many frames the picture is ready, for the ROMs that do not say it. The `game-boy-test-roms-howto.md` of
    # each suite gives the times, some of them in seconds, which are 59.73 frames and are rounded up here.
    FRAMES_PER_SECOND = 60
    FRAMES = {
      'blargg/cpu_instrs/' => 55 * FRAMES_PER_SECOND,
      'blargg/halt_bug' => 2 * FRAMES_PER_SECOND,
      'blargg/instr_timing/' => 1 * FRAMES_PER_SECOND,
      'blargg/interrupt_time/' => 2 * FRAMES_PER_SECOND,
      'blargg/mem_timing/' => 3 * FRAMES_PER_SECOND,
      'blargg/mem_timing-2/' => 4 * FRAMES_PER_SECOND,
      'bully/' => 30,
      'gambatte/' => 15,
      'little-things-gb/' => 30,
      # Its notes say "after first 40 frames". The last bank is written right after the fortieth, and is on the screen in
      # the next. SameBoy goes through the same pictures
      # (plans/17-mbc3-and-mbc5.md, decision 4).
      'mbc3-tester/' => 41,
      'scribbltests/statcount/' => 270,
      'scribbltests/' => 10,
      'strikethrough/' => 30,
      'turtle-tests/' => 30
    }.freeze

    # For the ROMs that say it. None of them takes more than half a second.
    LIMIT_IN_FRAMES = 60
    # LD B, B, which does nothing, and tells an emulator that the ROM ended.
    LAST_OPCODE = 0x40

    # Finds the picture for the DMG, next to the ROM, and the number of frames.
    def self.of(rom_path)
      name = rom_path.delete_suffix(File.extname(rom_path))
      picture_path = picture_paths(name).find { |candidate| File.file?(candidate) }
      raise PictureError, "#{rom_path} has no picture for the DMG next to it" unless picture_path

      suite = FRAMES.keys.find { |folder| rom_path.include?("/#{folder}") }

      new(rom_path:, picture_path:, frames: FRAMES[suite])
    end

    # One ROM has a dash in its name where its picture has an underscore.
    def self.picture_paths(name)
      folder, file = File.split(name)

      [file, file.tr('-', '_')].uniq.product(DMG_ENDINGS).map { |parts| File.join(folder, "#{parts.join}.png") }
    end
    private_class_method :picture_paths

    # With no `frames`, the picture is the one on the screen when the ROM says that it ended.
    def initialize(rom_path:, picture_path:, frames: nil, limit_in_frames: LIMIT_IN_FRAMES)
      @rom_path = rom_path
      @picture_path = picture_path
      @frames = frames
      @limit_in_frames = limit_in_frames
    end

    # What is different, in one sentence, or nil.
    def difference
      return "the ROM did not end in #{@limit_in_frames} frames" unless ours

      positions = ours.each_index.reject { |position| ours[position] == expected[position] }

      describe(positions) if positions.any?
    end

    # Writes the pictures as PNG files, and gives their paths. A ROM that did not end left none of ours.
    def save(directory)
      FileUtils.mkdir_p(directory)
      name = File.basename(@rom_path, '.*')

      { 'ours' => ours, 'expected' => expected }.compact.map do |whose, shades|
        File.join(directory, "#{name}-#{whose}.png").tap { |path| image_of(shades).save(path) }
      end
    end

    private

    # The pictures here are lists of shades, 0 to 3, row by row.
    def ours
      @ours ||= screen&.map { |colour| Ruby::Gbc::Dmg::GREY_SHADES.index(colour) }
    end

    def expected
      @expected ||= ChunkyPNG::Image.from_file(@picture_path).pixels.map { |pixel| shade_of(pixel) }
    end

    def shade_of(pixel)
      shade = SHADES.index { |level| pixel == ChunkyPNG::Color.grayscale(level) }

      shade || raise(PictureError, "#{@picture_path} has colours that the DMG does not have")
    end

    # The screen when the picture is ready, or nil if it never is.
    def screen
      console = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_file(@rom_path))
      ready = @frames ? run_frames(console) : run_to_the_end(console)

      console.frame_buffer if ready
    end

    def run_frames(console)
      @frames.times { console.run_frame }
    end

    def run_to_the_end(console)
      limit = @limit_in_frames * Ruby::Gbc::Ppu::FrameTiming::DOTS_PER_FRAME
      while console.bus.elapsed_dots < limit
        return true if console.bus.peek(console.cpu.program_counter) == LAST_OPCODE

        console.step
      end
    end

    def describe(positions)
      line, column = positions.first.divmod(Ruby::Gbc::Ppu::Picture::WIDTH)
      ours_there, expected_there = [ours, expected].map { |shades| SHADE_NAMES[shades[positions.first]] }

      "pixels that differ: #{positions.size}. The first, in column #{column} of line #{line}, is #{ours_there} " \
        "and should be #{expected_there}"
    end

    def image_of(shades)
      pixels = shades.map { |shade| ChunkyPNG::Color.grayscale(SHADES[shade]) }

      ChunkyPNG::Image.new(Ruby::Gbc::Ppu::Picture::WIDTH, Ruby::Gbc::Ppu::Picture::HEIGHT, pixels)
    end
  end
end
