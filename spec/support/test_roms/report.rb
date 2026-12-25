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

    ANSWERS = ->(path) { RomRun.from_file(path, limit_in_frames: LIMIT_IN_FRAMES).result.passed? }
    # Those of Blargg about the sound take up to 30 seconds of the console.
    SLOW_ANSWERS = ->(path) { RomRun.from_file(path).result.passed? }
    PICTURE = ->(path) { PictureComparison.of(path).difference.nil? }
    GAMBATTE = ->(path) { GambatteRun.new(path).passed? }

    COLOR = Ruby::Gbc::Models::CGB
    COLOR_ANSWERS = ->(path) {
      RomRun.from_file(path, limit_in_frames: LIMIT_IN_FRAMES, model_name: COLOR).result.passed?
    }
    SLOW_COLOR_ANSWERS = ->(path) { RomRun.from_file(path, model_name: COLOR).result.passed? }
    COLOR_GAMBATTE = ->(path) { GambatteRun.new(path, model_name: COLOR).passed? }

    # Only the ROMs whose names or pictures say that they are for the DMG.
    WITH_DMG_ANSWER = ->(path) { !GambatteRun.answer_in(path).nil? }
    WITH_DMG_PICTURE = ->(path) { Dir.glob("#{path.delete_suffix(File.extname(path)).tr('-', '?')}{-,_}dmg*.png").any? }

    WITH_COLOR_ANSWER = ->(path) { !GambatteRun.answer_in(path, model_name: COLOR).nil? }

    # Mealybug has pictures of two revisions of the CPU of the Color, and those of the C are more.
    REVISION_C = '_cgb_c'
    REVISION_D = '_cgb_d'

    MOONEYE = 'mooneye-test-suite/acceptance'

    # Those of Gambatte, whose names start alike and which are judged alike.
    def self.gambatte(title, folders, judge: GAMBATTE, filter: WITH_DMG_ANSWER)
      Group.new(title: "Gambatte, #{title}", patterns: ["gambatte/{#{folders}}/**/*.gb{,c}"], judge:, filter:)
    end
    private_class_method :gambatte

    def self.color_gambatte(title, folders)
      gambatte("#{title}, on the Color", folders, judge: COLOR_GAMBATTE, filter: WITH_COLOR_ANSWER)
    end
    private_class_method :color_gambatte

    # The ROMs whose pictures for the Color have names that end in this way.
    def self.color_pictures(title, patterns, ending)
      Group.new(
        title:,
        patterns:,
        judge: ->(path) { PictureComparison.of(path, model_name: COLOR, endings: [ending]).difference.nil? },
        filter: ->(path) { !PictureComparison.picture_of(path, [ending]).nil? }
      )
    end
    private_class_method :color_pictures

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
      gambatte('STAT, LY and mode 3', 'enable_display,ly*,lcdirq_precedence,m0*,m1,m2*,miscmstatirq,vram*'),
      gambatte('`sound`', 'sound'),
      Group.new(title: 'Blargg, `dmg_sound`', patterns: ['blargg/dmg_sound/rom_singles/*.gb'], judge: SLOW_ANSWERS),
      # Not those for the first Color, `cgb0`, and for the Game Boy Advance, `A`.
      Group.new(
        title: 'Mooneye, `misc`, on the Color',
        patterns: ['mooneye-test-suite/misc/**/{*C,*-cgb,*-cgbABCDE}.gb'],
        judge: COLOR_ANSWERS
      ),
      Group.new(
        title: 'The older Mooneye, `acceptance/gpu`, on the Color',
        patterns: ['mooneye-test-suite-wilbertpol/acceptance/gpu/*C.gb'],
        judge: COLOR_ANSWERS
      ),
      # The names of this suite say for which revisions of the CPU each ROM is, and `ncm` is Non-CGB mode.
      Group.new(
        title: 'AGE, for the CPU CGB C, on the Color',
        patterns: ['age-test-roms/{halt,lcd-align-ly,ly,oam,speed-switch,stat-*,vram}/*-{cgb,ncm}BC{,E}.gb'],
        judge: COLOR_ANSWERS
      ),
      color_pictures('`cgb-acid2` and `cgb-acid-hell`', ['cgb-acid*/*.gbc'], ''),
      color_pictures('`dmg-acid2` and `palettely`, on the Color', ['{dmg-acid2,scribbltests/palettely}/*.gb'], '-cgb'),
      color_pictures('Mealybug, pictures of the CPU CGB C', ['mealybug-tearoom-tests/**/*.gb{,c}'], REVISION_C),
      color_pictures('Mealybug, pictures of the CPU CGB D', ['mealybug-tearoom-tests/**/*.gb{,c}'], REVISION_D),
      # Some pictures of this suite do not say of which console they are. Its notes know only those that do.
      color_pictures('Gambatte, pictures of the Color', ['gambatte/**/*.gb{,c}'], '_cgb04c'),
      color_gambatte('`display_startstate`', 'display_startstate'),
      color_gambatte('`tima`, `div` and `serial`', 'tima,div,serial'),
      color_gambatte('`window`', 'window'),
      color_gambatte('`sprites`', 'sprites'),
      color_gambatte('`oamdma` and `oam_access`', 'oamdma,oam_access'),
      color_gambatte('`halt` and `irq_precedence`', 'halt,irq_precedence'),
      color_gambatte('STAT, LY and mode 3', 'enable_display,ly*,lcdirq_precedence,m0*,m1,m2*,miscmstatirq,vram*'),
      color_gambatte('`sound`', 'sound'),
      color_gambatte('`speedchange`', 'speedchange'),
      color_gambatte('`lcd_offset`', 'lcd_offset'),
      color_gambatte('`dma`', 'dma'),
      Group.new(
        title: 'Blargg, `cgb_sound`, on the Color',
        patterns: ['blargg/cgb_sound/rom_singles/*.gb'],
        judge: SLOW_COLOR_ANSWERS
      ),
      Group.new(title: 'SameSuite, `dma`, on the Color', patterns: ['same-suite/dma/*.gb'], judge: COLOR_ANSWERS),
      Group.new(
        title: 'SameSuite, `apu`, on the Color',
        patterns: ['same-suite/apu/**/*.gb'],
        judge: SLOW_COLOR_ANSWERS
      )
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
