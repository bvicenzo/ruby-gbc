# frozen_string_literal: true

require 'digest'
require 'zlib'

module Ruby
  module Gbc
    module Saves
      # A state of a console as the bytes of a file: a header that says what it is of, and then `Console#snapshot`,
      # compressed. `Marshal`, which reads the snapshot, can build any object, so a state is only read when all of the
      # header is right, and only from the folder of the user (plans/34-save-states.md, decision 1).
      class StateFormat
        MARK = "ruby-gbc state\n"
        # It goes up when the header or what follows it is written in another way, and when a variable of the core
        # starts to mean something else: the fingerprint of the code sees names and constants, and not meanings.
        VERSION = 1

        # The names of what the header has after the mark and the version: which console it is, the SHA-256 of the ROM,
        # that of the code, and when it was saved, in seconds from the start of 1970, with the lowest byte first.
        MARK_AND_VERSION = "a#{MARK.bytesize}C".freeze
        HEADER = "#{MARK_AND_VERSION}Ca32a32Q<".freeze
        HEADER_SIZE = [MARK, VERSION, 0, '', '', 0].pack(HEADER).bytesize

        ORIGINAL = 0
        COLOR = 1

        # What the core does not have, and so no state does.
        OUTSIDE_THE_CORE = %i[Frontends Saves CommandLine UserFolder DataFolder ConfigFolder ErrorSentence Debug].freeze

        # It builds a console of its own, to see what one is made of. Build it before the console that will be played:
        # Ruby only learns how large the objects of a class are from the first one, so those of a first console are kept
        # in another way than those that a state brings, and YJIT would run the game a quarter slower after a load
        # (docs/benchmarks.md, After a state is loaded).
        def initialize(cartridge:, model:)
          @console_kind = model == Dmg ? ORIGINAL : COLOR
          @rom_digest = Digest::SHA256.digest(cartridge.rom.pack(BatteryFile::UNSIGNED_BYTES))
          shape = Shape.digest(Console.new(cartridge:, model:))
          @fingerprint = Digest::SHA256.digest(shape + ConstantsDigest.of(Gbc, except: OUTSIDE_THE_CORE))
        end

        # What identifies the ROM, as text.
        def rom_digest = @rom_digest.unpack1('H*')

        # The console must not be running its boot ROM.
        def encode(console, saved_at:)
          header = [MARK, VERSION, @console_kind, @rom_digest, @fingerprint, saved_at].pack(HEADER)

          header + Zlib.deflate(console.snapshot)
        end

        # Takes the console back to the state, and gives when it was saved. Raises InvalidState, and then the console is
        # as it was.
        def restore(console, bytes)
          saved_at = check(bytes)
          console.restore(Zlib.inflate(bytes.byteslice(HEADER_SIZE..)))
          saved_at
        rescue Zlib::Error
          raise InvalidState, 'damaged'
        rescue ArgumentError, TypeError, NameError
          raise InvalidState, 'unreadable'
        end

        private

        def check(bytes)
          mark, version = bytes.unpack(MARK_AND_VERSION)
          raise InvalidState, 'not a state' unless mark == MARK
          raise InvalidState, 'of another version' unless version == VERSION
          raise InvalidState, 'damaged' if bytes.bytesize < HEADER_SIZE

          _mark, _version, console_kind, rom_digest, fingerprint, saved_at = bytes.unpack(HEADER)
          raise InvalidState, 'of another game' unless rom_digest == @rom_digest
          raise InvalidState, "of the #{name_of(console_kind)}" unless console_kind == @console_kind
          raise InvalidState, 'of another version' unless fingerprint == @fingerprint

          saved_at
        end

        def name_of(console_kind) = console_kind == COLOR ? 'Color' : 'original'
      end
    end
  end
end
