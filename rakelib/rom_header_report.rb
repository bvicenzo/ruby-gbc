# frozen_string_literal: true

# What `rake rom:header` prints: a cartridge's header in words, a field to a line.
class RomHeaderReport
  COLOR = { none: 'not supported', optional: 'supported, also runs on the original', required: 'required' }.freeze
  WRONG_CHECKSUM = 'wrong; a real console would not start this game'
  KIBIBYTE = 1_024
  MEBIBYTE = 1_024 * KIBIBYTE

  # `sha256` is that of the whole file, which identifies the dump.
  def initialize(header:, sha256:)
    @header = header
    @sha256 = sha256
  end

  def to_s
    <<~REPORT
      Title:    #{@header.title}
      Color:    #{COLOR.fetch(@header.cgb_support)}
      Mapper:   #{mapper}
      ROM:      #{size(@header.rom_size)}
      RAM:      #{size(@header.ram_size)}
      Checksum: #{@header.checksum_valid? ? 'right' : WRONG_CHECKSUM}
      SHA-256:  #{@sha256}
    REPORT
  end

  private

  # As the documentation writes a cartridge type: MBC3 + RAM + BATTERY.
  def mapper = [@header.type.mapper, *@header.type.features].join(' + ').upcase.tr('_', ' ')

  def size(bytes)
    return 'none' if bytes.zero?

    bytes < MEBIBYTE ? "#{bytes / KIBIBYTE} KiB" : "#{bytes / MEBIBYTE} MiB"
  end
end
