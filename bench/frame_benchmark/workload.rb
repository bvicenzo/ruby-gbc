# frozen_string_literal: true

module FrameBenchmark
  # The name given is of no workload.
  class UnknownWorkload < BenchmarkTools::Error; end

  Workload = Data.define(:name, :rom, :warm_up_frames, :measured_frames)

  # A ROM, the buttons that somebody presses in it, and which of its frames are measured. The warm-up takes the game to
  # where there is something to measure, and the JIT compiles meanwhile.
  class Workload
    FETCH_COMMAND = "bundle exec rake 'test_roms:fetch[roms]'"
    SCRIPTS = File.expand_path('scripts', __dir__)

    # What a game of the user needs is in docs/reference-games.md.
    ALL = [
      # A landscape whose layers scroll at different speeds, by the author of the Scribbltests.
      {
        name: 'fairylake',
        rom: 'spec/fixtures/test_roms/scribbltests/fairylake/fairylake.gb',
        warm_up_frames: 300,
        measured_frames: 1200
      },
      # A walk around the first town.
      { name: 'pokemon-red', rom: 'roms/pokemon-red.gb', warm_up_frames: 3720, measured_frames: 1200 },
      # The first fight.
      { name: 'king-of-fighters-95', rom: 'roms/king-of-fighters-95.gb', warm_up_frames: 1200, measured_frames: 1200 },
      { name: 'king-of-fighters-96', rom: 'roms/king-of-fighters-96.gb', warm_up_frames: 1200, measured_frames: 1200 },
      # A walk around the first town, on the Color.
      { name: 'pokemon-crystal', rom: 'roms/pokemon-crystal.gbc', warm_up_frames: 7740, measured_frames: 1200 },
      # Blargg's test of the CPU, which never rests. It doubles the speed of the Color, which none of our games does, and
      # goes back to normal between two of its parts. These frames are of one part, all at double speed.
      {
        name: 'cpu-instructions',
        rom: 'spec/fixtures/test_roms/blargg/cpu_instrs/cpu_instrs.gb',
        warm_up_frames: 860,
        measured_frames: 400
      }
    ].map { |workload| new(**workload, rom: File.join(BenchmarkTools::REPOSITORY, workload[:rom])) }.freeze

    # Those of a list of names with commas between them; or, with no list, those whose ROM is here.
    def self.chosen(names)
      return names.split(',').map { |name| named(name) } if names

      ALL.select(&:playable?).tap do |workloads|
        raise BenchmarkTools::Error, "there is no ROM to play: run #{FETCH_COMMAND}" if workloads.empty?
      end
    end

    def self.named(name)
      workload = ALL.find { |candidate| candidate.name == name }
      unless workload
        raise UnknownWorkload, "there is no workload #{name.inspect}; there are #{ALL.map(&:name).join(', ')}"
      end
      raise BenchmarkTools::Error, "#{name} needs #{workload.rom}" unless workload.playable?

      workload
    end
    private_class_method :named

    def playable? = File.file?(rom)

    def frames = warm_up_frames + measured_frames

    # Plays it until the frontend closes, on a new console, the one that the game was made for. The emulator must be
    # loaded.
    def play(frontend, configuration)
      cartridge = Ruby::Gbc::Cartridge::Loader.from_file(rom)
      console = Ruby::Gbc::Console.new(cartridge:, **model_for(cartridge))

      Ruby::Gbc::Frontends::Driver.new(console:, frontend:, jit: LateJit.new(configuration:)).run
    end

    # The buttons of each frame. A ROM that needs none has no file.
    def script
      path = File.join(SCRIPTS, "#{name}.yml")

      File.exist?(path) ? Ruby::Gbc::Joypad::Script.load(path) : Ruby::Gbc::Joypad::Script.new([])
    end

    private

    # The emulator may be an old one, to be compared with that of now. Before plan 25 it had the DMG alone, and nothing
    # to choose from.
    def model_for(cartridge)
      Ruby::Gbc.const_defined?(:Models) ? { model: Ruby::Gbc::Models.choose(cartridge.header) } : {}
    end
  end
end
