# frozen_string_literal: true

# Builds small ROM images in memory, so that a spec chooses what the header says without a file of anyone's. The default
# is the smallest valid cartridge: 32 KiB, no mapper, no RAM, a right logo and a right checksum.
# Addresses: https://gbdev.io/pandocs/The_Cartridge_Header.html
module RomImage
  SMALLEST_ROM_SIZE = 32_768
  LOGO_ADDRESS = 0x0104
  LOGO = [
    'CEED6666CC0D000B03730083000C000D0008111F8889000E',
    'DCCC6EE6DDDDD999BBBB67636E0EECCCDDDC999FBBB9333E'
  ].pack('H*H*').freeze
  TITLE_ADDRESS = 0x0134
  CODE_ADDRESSES = { cgb_flag: 0x0143, type: 0x0147, rom_size: 0x0148, ram_size: 0x0149 }.freeze
  CHECKSUMMED_ADDRESSES = (0x0134..0x014C)
  CHECKSUM_ADDRESS = 0x014D
  # The first byte after the header.
  PROGRAM_ADDRESS = 0x0150
  # Where the console starts, with room for one jump over the header: JP $0150.
  JUMP_TO_PROGRAM = { 0x0100 => 0xC3, 0x0101 => 0x50, 0x0102 => 0x01 }.freeze

  # The bytes of an image, as a binary String. `length` is its real size, and `codes` are the header's own codes, by the
  # names of CODE_ADDRESSES; without `cgb_flag`, $0143 is the 16th byte of the title. `replaced_bytes`, a hash of address
  # to byte, is applied last, after the checksum is computed.
  def self.build(title: '', length: SMALLEST_ROM_SIZE, replaced_bytes: {}, **codes)
    image = ("\x00" * length).b
    image[LOGO_ADDRESS, LOGO.bytesize] = LOGO
    image[TITLE_ADDRESS, title.bytesize] = title.b
    codes.each { |name, code| image.setbyte(CODE_ADDRESSES.fetch(name), code) }
    image.setbyte(CHECKSUM_ADDRESS, checksum_of(image))
    replaced_bytes.each { |address, byte| image.setbyte(address, byte) }

    image
  end

  # An image with a program right after the header, and a jump to it where the console starts. Each instruction is a list
  # of bytes; the program has `length` of them, taken in order and from the first again when they run out, so that a CPU
  # can take that many steps inside it.
  def self.with_program(instructions, length:, title: '')
    program = instructions.cycle.first(length).flatten

    program_bytes = program.each_with_index.to_h { |byte, position| [PROGRAM_ADDRESS + position, byte] }

    build(title:, replaced_bytes: JUMP_TO_PROGRAM.merge(program_bytes))
  end

  # An image whose program sends a text through the serial port, and then jumps to where it is for ever.
  def self.saying(text)
    # LD A, character; LDH ($01), A; LD A, $81; LDH ($02), A
    transfers = text.bytes.flat_map { |character| [[0x3E, character], [0xE0, 0x01], [0x3E, 0x81], [0xE0, 0x02]] }

    with_program([*transfers, [0x18, 0xFE]], length: transfers.size + 1)
  end

  # An image of a game with a battery, that adds 1 to the first byte of its RAM when it starts, and then jumps to where it
  # is for ever.
  def self.counting_in_its_ram
    # LD A, $0A; LD ($0000), A, which enables the RAM; LD HL, $A000; INC (HL); JR to itself
    program = [[0x3E, 0x0A], [0xEA, 0x00, 0x00], [0x21, 0x00, 0xA0], [0x34], [0x18, 0xFE]].flatten
    program_bytes = program.each_with_index.to_h { |byte, position| [PROGRAM_ADDRESS + position, byte] }

    build(type: 0x03, ram_size: 0x02, replaced_bytes: JUMP_TO_PROGRAM.merge(program_bytes))
  end

  # Each of the bytes subtracts itself and 1 from a checksum that starts at zero, so all of them at once subtract their
  # sum and their count.
  def self.checksum_of(image)
    checksummed_bytes = image.byteslice(CHECKSUMMED_ADDRESSES).bytes

    -(checksummed_bytes.sum + checksummed_bytes.size) % 256
  end
  private_class_method :checksum_of
end
