# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The second opcode table, which the prefix $CB opens: the byte after it says which of these instructions to run. It
      # is laid out as the main one, `Dispatch`, and the comments name the instructions as table A.2 of
      # https://gekkio.fi/files/gb-docs/gbctr.pdf does. Every row is full, so its last opcode is the `else`.
      # rubocop:disable-next Metrics/ModuleLength, Metrics/AbcSize, Metrics/CyclomaticComplexity, Naming/VariableNumber
      module PrefixedDispatch
        private

        def execute_prefixed(opcode)
          case opcode >> Bits::NIBBLE_WIDTH # glossary: high-nibble
          when 0x0 then execute_prefixed_row_0(opcode)
          when 0x1 then execute_prefixed_row_1(opcode)
          when 0x2 then execute_prefixed_row_2(opcode)
          when 0x3 then execute_prefixed_row_3(opcode)
          when 0x4 then execute_prefixed_row_4(opcode)
          when 0x5 then execute_prefixed_row_5(opcode)
          when 0x6 then execute_prefixed_row_6(opcode)
          when 0x7 then execute_prefixed_row_7(opcode)
          when 0x8 then execute_prefixed_row_8(opcode)
          when 0x9 then execute_prefixed_row_9(opcode)
          when 0xA then execute_prefixed_row_a(opcode)
          when 0xB then execute_prefixed_row_b(opcode)
          when 0xC then execute_prefixed_row_c(opcode)
          when 0xD then execute_prefixed_row_d(opcode)
          when 0xE then execute_prefixed_row_e(opcode)
          else execute_prefixed_row_f(opcode)
          end
        end

        def execute_prefixed_row_0(opcode)
          case opcode
          when 0x00 then @register_b = rotate_left_circular(@register_b) # RLC B
          when 0x01 then @register_c = rotate_left_circular(@register_c) # RLC C
          when 0x02 then @register_d = rotate_left_circular(@register_d) # RLC D
          when 0x03 then @register_e = rotate_left_circular(@register_e) # RLC E
          when 0x04 then @register_h = rotate_left_circular(@register_h) # RLC H
          when 0x05 then @register_l = rotate_left_circular(@register_l) # RLC L
          when 0x06 then @bus.write(address_in_hl, rotate_left_circular(@bus.read(address_in_hl))) # RLC (HL)
          when 0x07 then @accumulator = rotate_left_circular(@accumulator) # RLC A
          when 0x08 then @register_b = rotate_right_circular(@register_b) # RRC B
          when 0x09 then @register_c = rotate_right_circular(@register_c) # RRC C
          when 0x0A then @register_d = rotate_right_circular(@register_d) # RRC D
          when 0x0B then @register_e = rotate_right_circular(@register_e) # RRC E
          when 0x0C then @register_h = rotate_right_circular(@register_h) # RRC H
          when 0x0D then @register_l = rotate_right_circular(@register_l) # RRC L
          when 0x0E then @bus.write(address_in_hl, rotate_right_circular(@bus.read(address_in_hl))) # RRC (HL)
          else @accumulator = rotate_right_circular(@accumulator) # $0F, RRC A
          end
        end

        def execute_prefixed_row_1(opcode)
          case opcode
          when 0x10 then @register_b = rotate_left(@register_b) # RL B
          when 0x11 then @register_c = rotate_left(@register_c) # RL C
          when 0x12 then @register_d = rotate_left(@register_d) # RL D
          when 0x13 then @register_e = rotate_left(@register_e) # RL E
          when 0x14 then @register_h = rotate_left(@register_h) # RL H
          when 0x15 then @register_l = rotate_left(@register_l) # RL L
          when 0x16 then @bus.write(address_in_hl, rotate_left(@bus.read(address_in_hl))) # RL (HL)
          when 0x17 then @accumulator = rotate_left(@accumulator) # RL A
          when 0x18 then @register_b = rotate_right(@register_b) # RR B
          when 0x19 then @register_c = rotate_right(@register_c) # RR C
          when 0x1A then @register_d = rotate_right(@register_d) # RR D
          when 0x1B then @register_e = rotate_right(@register_e) # RR E
          when 0x1C then @register_h = rotate_right(@register_h) # RR H
          when 0x1D then @register_l = rotate_right(@register_l) # RR L
          when 0x1E then @bus.write(address_in_hl, rotate_right(@bus.read(address_in_hl))) # RR (HL)
          else @accumulator = rotate_right(@accumulator) # $1F, RR A
          end
        end

        def execute_prefixed_row_2(opcode)
          case opcode
          when 0x20 then @register_b = shift_left(@register_b) # SLA B
          when 0x21 then @register_c = shift_left(@register_c) # SLA C
          when 0x22 then @register_d = shift_left(@register_d) # SLA D
          when 0x23 then @register_e = shift_left(@register_e) # SLA E
          when 0x24 then @register_h = shift_left(@register_h) # SLA H
          when 0x25 then @register_l = shift_left(@register_l) # SLA L
          when 0x26 then @bus.write(address_in_hl, shift_left(@bus.read(address_in_hl))) # SLA (HL)
          when 0x27 then @accumulator = shift_left(@accumulator) # SLA A
          when 0x28 then @register_b = shift_right_keeping_sign(@register_b) # SRA B
          when 0x29 then @register_c = shift_right_keeping_sign(@register_c) # SRA C
          when 0x2A then @register_d = shift_right_keeping_sign(@register_d) # SRA D
          when 0x2B then @register_e = shift_right_keeping_sign(@register_e) # SRA E
          when 0x2C then @register_h = shift_right_keeping_sign(@register_h) # SRA H
          when 0x2D then @register_l = shift_right_keeping_sign(@register_l) # SRA L
          when 0x2E then @bus.write(address_in_hl, shift_right_keeping_sign(@bus.read(address_in_hl))) # SRA (HL)
          else @accumulator = shift_right_keeping_sign(@accumulator) # $2F, SRA A
          end
        end

        def execute_prefixed_row_3(opcode)
          case opcode
          when 0x30 then @register_b = swap_nibbles(@register_b) # SWAP B
          when 0x31 then @register_c = swap_nibbles(@register_c) # SWAP C
          when 0x32 then @register_d = swap_nibbles(@register_d) # SWAP D
          when 0x33 then @register_e = swap_nibbles(@register_e) # SWAP E
          when 0x34 then @register_h = swap_nibbles(@register_h) # SWAP H
          when 0x35 then @register_l = swap_nibbles(@register_l) # SWAP L
          when 0x36 then @bus.write(address_in_hl, swap_nibbles(@bus.read(address_in_hl))) # SWAP (HL)
          when 0x37 then @accumulator = swap_nibbles(@accumulator) # SWAP A
          when 0x38 then @register_b = shift_right(@register_b) # SRL B
          when 0x39 then @register_c = shift_right(@register_c) # SRL C
          when 0x3A then @register_d = shift_right(@register_d) # SRL D
          when 0x3B then @register_e = shift_right(@register_e) # SRL E
          when 0x3C then @register_h = shift_right(@register_h) # SRL H
          when 0x3D then @register_l = shift_right(@register_l) # SRL L
          when 0x3E then @bus.write(address_in_hl, shift_right(@bus.read(address_in_hl))) # SRL (HL)
          else @accumulator = shift_right(@accumulator) # $3F, SRL A
          end
        end

        def execute_prefixed_row_4(opcode)
          case opcode
          when 0x40 then test_bit(@register_b, Bits::BIT_0) # BIT 0, B
          when 0x41 then test_bit(@register_c, Bits::BIT_0) # BIT 0, C
          when 0x42 then test_bit(@register_d, Bits::BIT_0) # BIT 0, D
          when 0x43 then test_bit(@register_e, Bits::BIT_0) # BIT 0, E
          when 0x44 then test_bit(@register_h, Bits::BIT_0) # BIT 0, H
          when 0x45 then test_bit(@register_l, Bits::BIT_0) # BIT 0, L
          when 0x46 then test_bit(@bus.read(address_in_hl), Bits::BIT_0) # BIT 0, (HL)
          when 0x47 then test_bit(@accumulator, Bits::BIT_0) # BIT 0, A
          when 0x48 then test_bit(@register_b, Bits::BIT_1) # BIT 1, B
          when 0x49 then test_bit(@register_c, Bits::BIT_1) # BIT 1, C
          when 0x4A then test_bit(@register_d, Bits::BIT_1) # BIT 1, D
          when 0x4B then test_bit(@register_e, Bits::BIT_1) # BIT 1, E
          when 0x4C then test_bit(@register_h, Bits::BIT_1) # BIT 1, H
          when 0x4D then test_bit(@register_l, Bits::BIT_1) # BIT 1, L
          when 0x4E then test_bit(@bus.read(address_in_hl), Bits::BIT_1) # BIT 1, (HL)
          else test_bit(@accumulator, Bits::BIT_1) # $4F, BIT 1, A
          end
        end

        def execute_prefixed_row_5(opcode)
          case opcode
          when 0x50 then test_bit(@register_b, Bits::BIT_2) # BIT 2, B
          when 0x51 then test_bit(@register_c, Bits::BIT_2) # BIT 2, C
          when 0x52 then test_bit(@register_d, Bits::BIT_2) # BIT 2, D
          when 0x53 then test_bit(@register_e, Bits::BIT_2) # BIT 2, E
          when 0x54 then test_bit(@register_h, Bits::BIT_2) # BIT 2, H
          when 0x55 then test_bit(@register_l, Bits::BIT_2) # BIT 2, L
          when 0x56 then test_bit(@bus.read(address_in_hl), Bits::BIT_2) # BIT 2, (HL)
          when 0x57 then test_bit(@accumulator, Bits::BIT_2) # BIT 2, A
          when 0x58 then test_bit(@register_b, Bits::BIT_3) # BIT 3, B
          when 0x59 then test_bit(@register_c, Bits::BIT_3) # BIT 3, C
          when 0x5A then test_bit(@register_d, Bits::BIT_3) # BIT 3, D
          when 0x5B then test_bit(@register_e, Bits::BIT_3) # BIT 3, E
          when 0x5C then test_bit(@register_h, Bits::BIT_3) # BIT 3, H
          when 0x5D then test_bit(@register_l, Bits::BIT_3) # BIT 3, L
          when 0x5E then test_bit(@bus.read(address_in_hl), Bits::BIT_3) # BIT 3, (HL)
          else test_bit(@accumulator, Bits::BIT_3) # $5F, BIT 3, A
          end
        end

        def execute_prefixed_row_6(opcode)
          case opcode
          when 0x60 then test_bit(@register_b, Bits::BIT_4) # BIT 4, B
          when 0x61 then test_bit(@register_c, Bits::BIT_4) # BIT 4, C
          when 0x62 then test_bit(@register_d, Bits::BIT_4) # BIT 4, D
          when 0x63 then test_bit(@register_e, Bits::BIT_4) # BIT 4, E
          when 0x64 then test_bit(@register_h, Bits::BIT_4) # BIT 4, H
          when 0x65 then test_bit(@register_l, Bits::BIT_4) # BIT 4, L
          when 0x66 then test_bit(@bus.read(address_in_hl), Bits::BIT_4) # BIT 4, (HL)
          when 0x67 then test_bit(@accumulator, Bits::BIT_4) # BIT 4, A
          when 0x68 then test_bit(@register_b, Bits::BIT_5) # BIT 5, B
          when 0x69 then test_bit(@register_c, Bits::BIT_5) # BIT 5, C
          when 0x6A then test_bit(@register_d, Bits::BIT_5) # BIT 5, D
          when 0x6B then test_bit(@register_e, Bits::BIT_5) # BIT 5, E
          when 0x6C then test_bit(@register_h, Bits::BIT_5) # BIT 5, H
          when 0x6D then test_bit(@register_l, Bits::BIT_5) # BIT 5, L
          when 0x6E then test_bit(@bus.read(address_in_hl), Bits::BIT_5) # BIT 5, (HL)
          else test_bit(@accumulator, Bits::BIT_5) # $6F, BIT 5, A
          end
        end

        def execute_prefixed_row_7(opcode)
          case opcode
          when 0x70 then test_bit(@register_b, Bits::BIT_6) # BIT 6, B
          when 0x71 then test_bit(@register_c, Bits::BIT_6) # BIT 6, C
          when 0x72 then test_bit(@register_d, Bits::BIT_6) # BIT 6, D
          when 0x73 then test_bit(@register_e, Bits::BIT_6) # BIT 6, E
          when 0x74 then test_bit(@register_h, Bits::BIT_6) # BIT 6, H
          when 0x75 then test_bit(@register_l, Bits::BIT_6) # BIT 6, L
          when 0x76 then test_bit(@bus.read(address_in_hl), Bits::BIT_6) # BIT 6, (HL)
          when 0x77 then test_bit(@accumulator, Bits::BIT_6) # BIT 6, A
          when 0x78 then test_bit(@register_b, Bits::BIT_7) # BIT 7, B
          when 0x79 then test_bit(@register_c, Bits::BIT_7) # BIT 7, C
          when 0x7A then test_bit(@register_d, Bits::BIT_7) # BIT 7, D
          when 0x7B then test_bit(@register_e, Bits::BIT_7) # BIT 7, E
          when 0x7C then test_bit(@register_h, Bits::BIT_7) # BIT 7, H
          when 0x7D then test_bit(@register_l, Bits::BIT_7) # BIT 7, L
          when 0x7E then test_bit(@bus.read(address_in_hl), Bits::BIT_7) # BIT 7, (HL)
          else test_bit(@accumulator, Bits::BIT_7) # $7F, BIT 7, A
          end
        end

        def execute_prefixed_row_8(opcode)
          case opcode
          when 0x80 then @register_b = reset_bit(@register_b, Bits::BIT_0) # RES 0, B
          when 0x81 then @register_c = reset_bit(@register_c, Bits::BIT_0) # RES 0, C
          when 0x82 then @register_d = reset_bit(@register_d, Bits::BIT_0) # RES 0, D
          when 0x83 then @register_e = reset_bit(@register_e, Bits::BIT_0) # RES 0, E
          when 0x84 then @register_h = reset_bit(@register_h, Bits::BIT_0) # RES 0, H
          when 0x85 then @register_l = reset_bit(@register_l, Bits::BIT_0) # RES 0, L
          when 0x86 then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_0)) # RES 0, (HL)
          when 0x87 then @accumulator = reset_bit(@accumulator, Bits::BIT_0) # RES 0, A
          when 0x88 then @register_b = reset_bit(@register_b, Bits::BIT_1) # RES 1, B
          when 0x89 then @register_c = reset_bit(@register_c, Bits::BIT_1) # RES 1, C
          when 0x8A then @register_d = reset_bit(@register_d, Bits::BIT_1) # RES 1, D
          when 0x8B then @register_e = reset_bit(@register_e, Bits::BIT_1) # RES 1, E
          when 0x8C then @register_h = reset_bit(@register_h, Bits::BIT_1) # RES 1, H
          when 0x8D then @register_l = reset_bit(@register_l, Bits::BIT_1) # RES 1, L
          when 0x8E then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_1)) # RES 1, (HL)
          else @accumulator = reset_bit(@accumulator, Bits::BIT_1) # $8F, RES 1, A
          end
        end

        def execute_prefixed_row_9(opcode)
          case opcode
          when 0x90 then @register_b = reset_bit(@register_b, Bits::BIT_2) # RES 2, B
          when 0x91 then @register_c = reset_bit(@register_c, Bits::BIT_2) # RES 2, C
          when 0x92 then @register_d = reset_bit(@register_d, Bits::BIT_2) # RES 2, D
          when 0x93 then @register_e = reset_bit(@register_e, Bits::BIT_2) # RES 2, E
          when 0x94 then @register_h = reset_bit(@register_h, Bits::BIT_2) # RES 2, H
          when 0x95 then @register_l = reset_bit(@register_l, Bits::BIT_2) # RES 2, L
          when 0x96 then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_2)) # RES 2, (HL)
          when 0x97 then @accumulator = reset_bit(@accumulator, Bits::BIT_2) # RES 2, A
          when 0x98 then @register_b = reset_bit(@register_b, Bits::BIT_3) # RES 3, B
          when 0x99 then @register_c = reset_bit(@register_c, Bits::BIT_3) # RES 3, C
          when 0x9A then @register_d = reset_bit(@register_d, Bits::BIT_3) # RES 3, D
          when 0x9B then @register_e = reset_bit(@register_e, Bits::BIT_3) # RES 3, E
          when 0x9C then @register_h = reset_bit(@register_h, Bits::BIT_3) # RES 3, H
          when 0x9D then @register_l = reset_bit(@register_l, Bits::BIT_3) # RES 3, L
          when 0x9E then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_3)) # RES 3, (HL)
          else @accumulator = reset_bit(@accumulator, Bits::BIT_3) # $9F, RES 3, A
          end
        end

        def execute_prefixed_row_a(opcode)
          case opcode
          when 0xA0 then @register_b = reset_bit(@register_b, Bits::BIT_4) # RES 4, B
          when 0xA1 then @register_c = reset_bit(@register_c, Bits::BIT_4) # RES 4, C
          when 0xA2 then @register_d = reset_bit(@register_d, Bits::BIT_4) # RES 4, D
          when 0xA3 then @register_e = reset_bit(@register_e, Bits::BIT_4) # RES 4, E
          when 0xA4 then @register_h = reset_bit(@register_h, Bits::BIT_4) # RES 4, H
          when 0xA5 then @register_l = reset_bit(@register_l, Bits::BIT_4) # RES 4, L
          when 0xA6 then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_4)) # RES 4, (HL)
          when 0xA7 then @accumulator = reset_bit(@accumulator, Bits::BIT_4) # RES 4, A
          when 0xA8 then @register_b = reset_bit(@register_b, Bits::BIT_5) # RES 5, B
          when 0xA9 then @register_c = reset_bit(@register_c, Bits::BIT_5) # RES 5, C
          when 0xAA then @register_d = reset_bit(@register_d, Bits::BIT_5) # RES 5, D
          when 0xAB then @register_e = reset_bit(@register_e, Bits::BIT_5) # RES 5, E
          when 0xAC then @register_h = reset_bit(@register_h, Bits::BIT_5) # RES 5, H
          when 0xAD then @register_l = reset_bit(@register_l, Bits::BIT_5) # RES 5, L
          when 0xAE then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_5)) # RES 5, (HL)
          else @accumulator = reset_bit(@accumulator, Bits::BIT_5) # $AF, RES 5, A
          end
        end

        def execute_prefixed_row_b(opcode)
          case opcode
          when 0xB0 then @register_b = reset_bit(@register_b, Bits::BIT_6) # RES 6, B
          when 0xB1 then @register_c = reset_bit(@register_c, Bits::BIT_6) # RES 6, C
          when 0xB2 then @register_d = reset_bit(@register_d, Bits::BIT_6) # RES 6, D
          when 0xB3 then @register_e = reset_bit(@register_e, Bits::BIT_6) # RES 6, E
          when 0xB4 then @register_h = reset_bit(@register_h, Bits::BIT_6) # RES 6, H
          when 0xB5 then @register_l = reset_bit(@register_l, Bits::BIT_6) # RES 6, L
          when 0xB6 then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_6)) # RES 6, (HL)
          when 0xB7 then @accumulator = reset_bit(@accumulator, Bits::BIT_6) # RES 6, A
          when 0xB8 then @register_b = reset_bit(@register_b, Bits::BIT_7) # RES 7, B
          when 0xB9 then @register_c = reset_bit(@register_c, Bits::BIT_7) # RES 7, C
          when 0xBA then @register_d = reset_bit(@register_d, Bits::BIT_7) # RES 7, D
          when 0xBB then @register_e = reset_bit(@register_e, Bits::BIT_7) # RES 7, E
          when 0xBC then @register_h = reset_bit(@register_h, Bits::BIT_7) # RES 7, H
          when 0xBD then @register_l = reset_bit(@register_l, Bits::BIT_7) # RES 7, L
          when 0xBE then @bus.write(address_in_hl, reset_bit(@bus.read(address_in_hl), Bits::BIT_7)) # RES 7, (HL)
          else @accumulator = reset_bit(@accumulator, Bits::BIT_7) # $BF, RES 7, A
          end
        end

        def execute_prefixed_row_c(opcode)
          case opcode
          when 0xC0 then @register_b = set_bit(@register_b, Bits::BIT_0) # SET 0, B
          when 0xC1 then @register_c = set_bit(@register_c, Bits::BIT_0) # SET 0, C
          when 0xC2 then @register_d = set_bit(@register_d, Bits::BIT_0) # SET 0, D
          when 0xC3 then @register_e = set_bit(@register_e, Bits::BIT_0) # SET 0, E
          when 0xC4 then @register_h = set_bit(@register_h, Bits::BIT_0) # SET 0, H
          when 0xC5 then @register_l = set_bit(@register_l, Bits::BIT_0) # SET 0, L
          when 0xC6 then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_0)) # SET 0, (HL)
          when 0xC7 then @accumulator = set_bit(@accumulator, Bits::BIT_0) # SET 0, A
          when 0xC8 then @register_b = set_bit(@register_b, Bits::BIT_1) # SET 1, B
          when 0xC9 then @register_c = set_bit(@register_c, Bits::BIT_1) # SET 1, C
          when 0xCA then @register_d = set_bit(@register_d, Bits::BIT_1) # SET 1, D
          when 0xCB then @register_e = set_bit(@register_e, Bits::BIT_1) # SET 1, E
          when 0xCC then @register_h = set_bit(@register_h, Bits::BIT_1) # SET 1, H
          when 0xCD then @register_l = set_bit(@register_l, Bits::BIT_1) # SET 1, L
          when 0xCE then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_1)) # SET 1, (HL)
          else @accumulator = set_bit(@accumulator, Bits::BIT_1) # $CF, SET 1, A
          end
        end

        def execute_prefixed_row_d(opcode)
          case opcode
          when 0xD0 then @register_b = set_bit(@register_b, Bits::BIT_2) # SET 2, B
          when 0xD1 then @register_c = set_bit(@register_c, Bits::BIT_2) # SET 2, C
          when 0xD2 then @register_d = set_bit(@register_d, Bits::BIT_2) # SET 2, D
          when 0xD3 then @register_e = set_bit(@register_e, Bits::BIT_2) # SET 2, E
          when 0xD4 then @register_h = set_bit(@register_h, Bits::BIT_2) # SET 2, H
          when 0xD5 then @register_l = set_bit(@register_l, Bits::BIT_2) # SET 2, L
          when 0xD6 then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_2)) # SET 2, (HL)
          when 0xD7 then @accumulator = set_bit(@accumulator, Bits::BIT_2) # SET 2, A
          when 0xD8 then @register_b = set_bit(@register_b, Bits::BIT_3) # SET 3, B
          when 0xD9 then @register_c = set_bit(@register_c, Bits::BIT_3) # SET 3, C
          when 0xDA then @register_d = set_bit(@register_d, Bits::BIT_3) # SET 3, D
          when 0xDB then @register_e = set_bit(@register_e, Bits::BIT_3) # SET 3, E
          when 0xDC then @register_h = set_bit(@register_h, Bits::BIT_3) # SET 3, H
          when 0xDD then @register_l = set_bit(@register_l, Bits::BIT_3) # SET 3, L
          when 0xDE then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_3)) # SET 3, (HL)
          else @accumulator = set_bit(@accumulator, Bits::BIT_3) # $DF, SET 3, A
          end
        end

        def execute_prefixed_row_e(opcode)
          case opcode
          when 0xE0 then @register_b = set_bit(@register_b, Bits::BIT_4) # SET 4, B
          when 0xE1 then @register_c = set_bit(@register_c, Bits::BIT_4) # SET 4, C
          when 0xE2 then @register_d = set_bit(@register_d, Bits::BIT_4) # SET 4, D
          when 0xE3 then @register_e = set_bit(@register_e, Bits::BIT_4) # SET 4, E
          when 0xE4 then @register_h = set_bit(@register_h, Bits::BIT_4) # SET 4, H
          when 0xE5 then @register_l = set_bit(@register_l, Bits::BIT_4) # SET 4, L
          when 0xE6 then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_4)) # SET 4, (HL)
          when 0xE7 then @accumulator = set_bit(@accumulator, Bits::BIT_4) # SET 4, A
          when 0xE8 then @register_b = set_bit(@register_b, Bits::BIT_5) # SET 5, B
          when 0xE9 then @register_c = set_bit(@register_c, Bits::BIT_5) # SET 5, C
          when 0xEA then @register_d = set_bit(@register_d, Bits::BIT_5) # SET 5, D
          when 0xEB then @register_e = set_bit(@register_e, Bits::BIT_5) # SET 5, E
          when 0xEC then @register_h = set_bit(@register_h, Bits::BIT_5) # SET 5, H
          when 0xED then @register_l = set_bit(@register_l, Bits::BIT_5) # SET 5, L
          when 0xEE then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_5)) # SET 5, (HL)
          else @accumulator = set_bit(@accumulator, Bits::BIT_5) # $EF, SET 5, A
          end
        end

        def execute_prefixed_row_f(opcode)
          case opcode
          when 0xF0 then @register_b = set_bit(@register_b, Bits::BIT_6) # SET 6, B
          when 0xF1 then @register_c = set_bit(@register_c, Bits::BIT_6) # SET 6, C
          when 0xF2 then @register_d = set_bit(@register_d, Bits::BIT_6) # SET 6, D
          when 0xF3 then @register_e = set_bit(@register_e, Bits::BIT_6) # SET 6, E
          when 0xF4 then @register_h = set_bit(@register_h, Bits::BIT_6) # SET 6, H
          when 0xF5 then @register_l = set_bit(@register_l, Bits::BIT_6) # SET 6, L
          when 0xF6 then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_6)) # SET 6, (HL)
          when 0xF7 then @accumulator = set_bit(@accumulator, Bits::BIT_6) # SET 6, A
          when 0xF8 then @register_b = set_bit(@register_b, Bits::BIT_7) # SET 7, B
          when 0xF9 then @register_c = set_bit(@register_c, Bits::BIT_7) # SET 7, C
          when 0xFA then @register_d = set_bit(@register_d, Bits::BIT_7) # SET 7, D
          when 0xFB then @register_e = set_bit(@register_e, Bits::BIT_7) # SET 7, E
          when 0xFC then @register_h = set_bit(@register_h, Bits::BIT_7) # SET 7, H
          when 0xFD then @register_l = set_bit(@register_l, Bits::BIT_7) # SET 7, L
          when 0xFE then @bus.write(address_in_hl, set_bit(@bus.read(address_in_hl), Bits::BIT_7)) # SET 7, (HL)
          else @accumulator = set_bit(@accumulator, Bits::BIT_7) # $FF, SET 7, A
          end
        end
      end
    end
  end
end
