# frozen_string_literal: true

module TestRoms
  # Runs many ROMs, counts how many pass in each group, and writes the table of docs/test-roms.md. Unlike the suite, it
  # has the ROMs that do not pass too. Those whose cartridge has a chip that the emulator does not know yet are not run,
  # and are counted apart.
  class Report
    # `patterns` are of file names. `judge` takes the path of a ROM and says whether it passes, and `filter` whether it
    # is one of the group.
    Group = Data.define(:title, :patterns, :judge, :filter) do
      def initialize(title:, patterns:, judge:, filter: ->(_path) { true }) = super
    end

    # The longest of these ROMs of Mooneye needs 6 seconds of the console.
    LIMIT_IN_FRAMES = 400
    # The frames after which Gambatte looks at the screen.
    GAMBATTE_FRAMES = 15
    # What the name of a ROM of Gambatte says that a DMG shows.
    GAMBATTE_ANSWER = /dmg08[^.]*?_out(\h+)/

    ANSWERS = ->(path) { RomRun.from_file(path, limit_in_frames: LIMIT_IN_FRAMES).result.passed? }
    PICTURE = ->(path) { PictureComparison.of(path).difference.nil? }
    DIGITS = ->(path) {
      console = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_file(path))
      GAMBATTE_FRAMES.times { console.run_frame }

      ScreenText.new(console.frame_buffer).to_s.start_with?(path[GAMBATTE_ANSWER, 1].upcase)
    }

    # Only the ROMs whose names or pictures say that they are for the DMG.
    WITH_DMG_ANSWER = ->(path) { path.match?(GAMBATTE_ANSWER) }
    WITH_DMG_PICTURE = ->(path) { Dir.glob("#{path.delete_suffix(File.extname(path)).tr('-', '?')}{-,_}dmg*.png").any? }

    MOONEYE = 'mooneye-test-suite/acceptance'

    # Those of Gambatte, whose names start alike and which are judged alike.
    def self.gambatte(title, folders)
      Group.new(
        title: "Gambatte, #{title}",
        patterns: ["gambatte/{#{folders}}/**/*.gb{,c}"],
        judge: DIGITS,
        filter: WITH_DMG_ANSWER
      )
    end
    private_class_method :gambatte

    # In the names of the older Mooneye, `C` is the Color, and `GS` the DMG and the Super Game Boy.
    GROUPS = [
      Group.new(title: 'Mooneye, `acceptance/ppu`', patterns: ["#{MOONEYE}/ppu/*.gb"], judge: ANSWERS),
      Group.new(
        title: 'Mooneye, timer and interrupts',
        patterns: ["#{MOONEYE}/{timer,interrupts}/*.gb"],
        judge: ANSWERS
      ),
      Group.new(title: 'Mooneye, OAM DMA', patterns: ["#{MOONEYE}/oam_dma{_*,/*}.gb"], judge: ANSWERS),
      Group.new(
        title: 'The older Mooneye, `acceptance/gpu`',
        patterns: ['mooneye-test-suite-wilbertpol/acceptance/gpu/*[^C].gb'],
        judge: ANSWERS
      ),
      Group.new(
        title: 'GBMicrotest, timer',
        patterns: ['gbmicrotest/{timer,div,poweron_div,int_timer}*.gb'],
        judge: ANSWERS
      ),
      Group.new(
        title: 'GBMicrotest, mode 0, objects and window',
        patterns: ['gbmicrotest/{hblank,int_hblank,sprite,ppu_sprite0,win}*.gb'],
        judge: ANSWERS
      ),
      Group.new(
        title: 'Mealybug, pictures of the DMG',
        patterns: ['mealybug-tearoom-tests/ppu/*.gb'],
        judge: PICTURE,
        filter: WITH_DMG_PICTURE
      ),
      Group.new(
        title: '`dmg-acid2` and `strikethrough`',
        patterns: ['{dmg-acid2,strikethrough}/*.gb'],
        judge: PICTURE,
        filter: WITH_DMG_PICTURE
      ),
      Group.new(
        title: 'Gambatte, pictures of the DMG',
        patterns: ['gambatte/**/*.gb{,c}'],
        judge: PICTURE,
        filter: WITH_DMG_PICTURE
      ),
      gambatte('`tima`, `div` and `serial`', 'tima,div,serial'),
      gambatte('`window`', 'window'),
      gambatte('`sprites`', 'sprites'),
      gambatte('`oamdma` and `oam_access`', 'oamdma,oam_access'),
      gambatte('`halt` and `irq_precedence`', 'halt,irq_precedence'),
      gambatte('STAT, LY and mode 3', 'enable_display,ly*,lcdirq_precedence,m0*,m1,m2*,miscmstatirq,vram*')
    ].freeze

    HEADER = "| ROMs | Pass | Fail | Not run | Those that fail |\n|---|---:|---:|---:|---|\n"
    # How many of the ROMs that fail are named.
    NAMES_LIMIT = 10
    MARKED = %r{(<!-- report -->\n).*(<!-- /report -->)}m

    def initialize(groups: GROUPS, directory: DIRECTORY)
      @groups = groups
      @directory = directory
    end

    def to_markdown = @to_markdown ||= HEADER + @groups.map { |group| row(group) }.join

    # Puts the table in a document, between its marks.
    def write_into(document)
      text = File.read(document)

      File.write(document, text.sub(MARKED) { "#{Regexp.last_match(1)}#{to_markdown}#{Regexp.last_match(2)}" })
    end

    private

    def row(group)
      paths = Dir.glob(group.patterns.map { |pattern| File.join(@directory, pattern) }).select(&group.filter)
      by_outcome = paths.group_by { |path| outcome(path, group.judge) }
      failed = by_outcome.fetch(:failed, [])
      counts = [by_outcome.fetch(:passed, []), failed, by_outcome.fetch(:not_run, [])].map(&:size)

      "| #{[group.title, *counts, names(failed)].join(' | ')} |\n"
    end

    def outcome(path, judge)
      judge.call(path) ? :passed : :failed
    rescue Ruby::Gbc::Mappers::Unsupported
      :not_run
    end

    def names(failed)
      listed = failed.first(NAMES_LIMIT).map { |path| "`#{File.basename(path, '.*')}`" }.join(', ')
      left = failed.size - NAMES_LIMIT

      left.positive? ? "#{listed} and #{left} more" : listed
    end
  end
end
