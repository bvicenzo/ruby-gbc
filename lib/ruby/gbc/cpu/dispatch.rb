# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # Which instruction each opcode is, laid out as the opcode table (https://gbdev.io/gb-opcodes/optables/): one
      # `case` chooses the row, by the high 4 bits of the opcode, and each row is a method with a `case` for its columns.
      # Two levels run faster than one of 256. A JIT compiles a whole method at once, and the table in a single one
      # stopped the game for a tenth of a second (docs/architecture.md, decision 5).
      #
      # The comments name the instructions as table A.1 of https://gekkio.fi/files/gb-docs/gbctr.pdf does. `n` and `nn`
      # are the 8 or 16 bits after the opcode, `e` is 8 bits with a sign, and parentheses are the byte at an address. In a
      # row that is full, the last opcode is the `else`, because a `case` with no `else` has a branch that never runs. In
      # the rows $D, $E and $F the `else` is the undefined opcodes, so a line that is missing there would lock the CPU up.
      # rubocop:disable-next Metrics/ModuleLength, Metrics/AbcSize, Metrics/CyclomaticComplexity, Naming/VariableNumber
      module Dispatch
        private

        # The rows are complete on purpose: Ruby jumps straight to the branch of a literal, and the table can be compared
        # with the published one line by line.
        def execute(opcode)
          case opcode >> Bits::NIBBLE_WIDTH # glossary: high-nibble
          when 0x0 then execute_row_0(opcode)
          when 0x1 then execute_row_1(opcode)
          when 0x2 then execute_row_2(opcode)
          when 0x3 then execute_row_3(opcode)
          when 0x4 then execute_row_4(opcode)
          when 0x5 then execute_row_5(opcode)
          when 0x6 then execute_row_6(opcode)
          when 0x7 then execute_row_7(opcode)
          when 0x8 then execute_row_8(opcode)
          when 0x9 then execute_row_9(opcode)
          when 0xA then execute_row_a(opcode)
          when 0xB then execute_row_b(opcode)
          when 0xC then execute_row_c(opcode)
          when 0xD then execute_row_d(opcode)
          when 0xE then execute_row_e(opcode)
          else execute_row_f(opcode)
          end
        end

        def execute_row_0(opcode)
          case opcode
          when 0x00 then nil # NOP
          when 0x01 then load_bc(fetch_word) # LD BC, nn
          when 0x02 then @bus.write(address_in_bc, @accumulator) # LD (BC), A
          when 0x03 then load_bc(increment_word(address_in_bc)) # INC BC
          when 0x04 then @register_b = increment(@register_b) # INC B
          when 0x05 then @register_b = decrement(@register_b) # DEC B
          when 0x06 then @register_b = fetch_byte # LD B, n
          when 0x07 then keep_rotated_accumulator(rotate_left_circular(@accumulator)) # RLCA
          when 0x08 then store_stack_pointer(fetch_word) # LD (nn), SP
          when 0x09 then add_to_hl(address_in_bc) # ADD HL, BC
          when 0x0A then @accumulator = @bus.read(address_in_bc) # LD A, (BC)
          when 0x0B then load_bc(decrement_word(address_in_bc)) # DEC BC
          when 0x0C then @register_c = increment(@register_c) # INC C
          when 0x0D then @register_c = decrement(@register_c) # DEC C
          when 0x0E then @register_c = fetch_byte # LD C, n
          else keep_rotated_accumulator(rotate_right_circular(@accumulator)) # $0F, RRCA
          end
        end

        def execute_row_1(opcode)
          case opcode
          when 0x10 then stop # STOP
          when 0x11 then load_de(fetch_word) # LD DE, nn
          when 0x12 then @bus.write(address_in_de, @accumulator) # LD (DE), A
          when 0x13 then load_de(increment_word(address_in_de)) # INC DE
          when 0x14 then @register_d = increment(@register_d) # INC D
          when 0x15 then @register_d = decrement(@register_d) # DEC D
          when 0x16 then @register_d = fetch_byte # LD D, n
          when 0x17 then keep_rotated_accumulator(rotate_left(@accumulator)) # RLA
          when 0x18 then jump_relative(fetch_byte) # JR e
          when 0x19 then add_to_hl(address_in_de) # ADD HL, DE
          when 0x1A then @accumulator = @bus.read(address_in_de) # LD A, (DE)
          when 0x1B then load_de(decrement_word(address_in_de)) # DEC DE
          when 0x1C then @register_e = increment(@register_e) # INC E
          when 0x1D then @register_e = decrement(@register_e) # DEC E
          when 0x1E then @register_e = fetch_byte # LD E, n
          else keep_rotated_accumulator(rotate_right(@accumulator)) # $1F, RRA
          end
        end

        def execute_row_2(opcode)
          case opcode
          when 0x20 then jump_relative_if(!@flags.zero?) # JR NZ, e
          when 0x21 then load_hl(fetch_word) # LD HL, nn
          when 0x22 then @bus.write(address_in_hl_then_increment, @accumulator) # LD (HL+), A
          when 0x23 then load_hl(increment_word(address_in_hl)) # INC HL
          when 0x24 then @register_h = increment(@register_h) # INC H
          when 0x25 then @register_h = decrement(@register_h) # DEC H
          when 0x26 then @register_h = fetch_byte # LD H, n
          when 0x27 then decimal_adjust # DAA
          when 0x28 then jump_relative_if(@flags.zero?) # JR Z, e
          when 0x29 then add_to_hl(address_in_hl) # ADD HL, HL
          when 0x2A then @accumulator = @bus.read(address_in_hl_then_increment) # LD A, (HL+)
          when 0x2B then load_hl(decrement_word(address_in_hl)) # DEC HL
          when 0x2C then @register_l = increment(@register_l) # INC L
          when 0x2D then @register_l = decrement(@register_l) # DEC L
          when 0x2E then @register_l = fetch_byte # LD L, n
          else complement_accumulator # $2F, CPL
          end
        end

        def execute_row_3(opcode)
          case opcode
          when 0x30 then jump_relative_if(!@flags.carry?) # JR NC, e
          when 0x31 then @stack_pointer = fetch_word # LD SP, nn
          when 0x32 then @bus.write(address_in_hl_then_decrement, @accumulator) # LD (HL-), A
          when 0x33 then @stack_pointer = increment_word(@stack_pointer) # INC SP
          when 0x34 then @bus.write(address_in_hl, increment(@bus.read(address_in_hl))) # INC (HL)
          when 0x35 then @bus.write(address_in_hl, decrement(@bus.read(address_in_hl))) # DEC (HL)
          when 0x36 then @bus.write(address_in_hl, fetch_byte) # LD (HL), n
          when 0x37 then set_carry_flag # SCF
          when 0x38 then jump_relative_if(@flags.carry?) # JR C, e
          when 0x39 then add_to_hl(@stack_pointer) # ADD HL, SP
          when 0x3A then @accumulator = @bus.read(address_in_hl_then_decrement) # LD A, (HL-)
          when 0x3B then @stack_pointer = decrement_word(@stack_pointer) # DEC SP
          when 0x3C then @accumulator = increment(@accumulator) # INC A
          when 0x3D then @accumulator = decrement(@accumulator) # DEC A
          when 0x3E then @accumulator = fetch_byte # LD A, n
          else complement_carry_flag # $3F, CCF
          end
        end

        def execute_row_4(opcode)
          case opcode
          when 0x40 then nil # LD B, B
          when 0x41 then @register_b = @register_c # LD B, C
          when 0x42 then @register_b = @register_d # LD B, D
          when 0x43 then @register_b = @register_e # LD B, E
          when 0x44 then @register_b = @register_h # LD B, H
          when 0x45 then @register_b = @register_l # LD B, L
          when 0x46 then @register_b = @bus.read(address_in_hl) # LD B, (HL)
          when 0x47 then @register_b = @accumulator # LD B, A
          when 0x48 then @register_c = @register_b # LD C, B
          when 0x49 then nil # LD C, C
          when 0x4A then @register_c = @register_d # LD C, D
          when 0x4B then @register_c = @register_e # LD C, E
          when 0x4C then @register_c = @register_h # LD C, H
          when 0x4D then @register_c = @register_l # LD C, L
          when 0x4E then @register_c = @bus.read(address_in_hl) # LD C, (HL)
          else @register_c = @accumulator # $4F, LD C, A
          end
        end

        def execute_row_5(opcode)
          case opcode
          when 0x50 then @register_d = @register_b # LD D, B
          when 0x51 then @register_d = @register_c # LD D, C
          when 0x52 then nil # LD D, D
          when 0x53 then @register_d = @register_e # LD D, E
          when 0x54 then @register_d = @register_h # LD D, H
          when 0x55 then @register_d = @register_l # LD D, L
          when 0x56 then @register_d = @bus.read(address_in_hl) # LD D, (HL)
          when 0x57 then @register_d = @accumulator # LD D, A
          when 0x58 then @register_e = @register_b # LD E, B
          when 0x59 then @register_e = @register_c # LD E, C
          when 0x5A then @register_e = @register_d # LD E, D
          when 0x5B then nil # LD E, E
          when 0x5C then @register_e = @register_h # LD E, H
          when 0x5D then @register_e = @register_l # LD E, L
          when 0x5E then @register_e = @bus.read(address_in_hl) # LD E, (HL)
          else @register_e = @accumulator # $5F, LD E, A
          end
        end

        def execute_row_6(opcode)
          case opcode
          when 0x60 then @register_h = @register_b # LD H, B
          when 0x61 then @register_h = @register_c # LD H, C
          when 0x62 then @register_h = @register_d # LD H, D
          when 0x63 then @register_h = @register_e # LD H, E
          when 0x64 then nil # LD H, H
          when 0x65 then @register_h = @register_l # LD H, L
          when 0x66 then @register_h = @bus.read(address_in_hl) # LD H, (HL)
          when 0x67 then @register_h = @accumulator # LD H, A
          when 0x68 then @register_l = @register_b # LD L, B
          when 0x69 then @register_l = @register_c # LD L, C
          when 0x6A then @register_l = @register_d # LD L, D
          when 0x6B then @register_l = @register_e # LD L, E
          when 0x6C then @register_l = @register_h # LD L, H
          when 0x6D then nil # LD L, L
          when 0x6E then @register_l = @bus.read(address_in_hl) # LD L, (HL)
          else @register_l = @accumulator # $6F, LD L, A
          end
        end

        def execute_row_7(opcode)
          case opcode
          when 0x70 then @bus.write(address_in_hl, @register_b) # LD (HL), B
          when 0x71 then @bus.write(address_in_hl, @register_c) # LD (HL), C
          when 0x72 then @bus.write(address_in_hl, @register_d) # LD (HL), D
          when 0x73 then @bus.write(address_in_hl, @register_e) # LD (HL), E
          when 0x74 then @bus.write(address_in_hl, @register_h) # LD (HL), H
          when 0x75 then @bus.write(address_in_hl, @register_l) # LD (HL), L
          when 0x76 then halt # HALT
          when 0x77 then @bus.write(address_in_hl, @accumulator) # LD (HL), A
          when 0x78 then @accumulator = @register_b # LD A, B
          when 0x79 then @accumulator = @register_c # LD A, C
          when 0x7A then @accumulator = @register_d # LD A, D
          when 0x7B then @accumulator = @register_e # LD A, E
          when 0x7C then @accumulator = @register_h # LD A, H
          when 0x7D then @accumulator = @register_l # LD A, L
          when 0x7E then @accumulator = @bus.read(address_in_hl) # LD A, (HL)
          else nil # $7F, LD A, A
          end
        end

        def execute_row_8(opcode)
          case opcode
          when 0x80 then add(@register_b) # ADD B
          when 0x81 then add(@register_c) # ADD C
          when 0x82 then add(@register_d) # ADD D
          when 0x83 then add(@register_e) # ADD E
          when 0x84 then add(@register_h) # ADD H
          when 0x85 then add(@register_l) # ADD L
          when 0x86 then add(@bus.read(address_in_hl)) # ADD (HL)
          when 0x87 then add(@accumulator) # ADD A
          when 0x88 then add_with_carry(@register_b) # ADC B
          when 0x89 then add_with_carry(@register_c) # ADC C
          when 0x8A then add_with_carry(@register_d) # ADC D
          when 0x8B then add_with_carry(@register_e) # ADC E
          when 0x8C then add_with_carry(@register_h) # ADC H
          when 0x8D then add_with_carry(@register_l) # ADC L
          when 0x8E then add_with_carry(@bus.read(address_in_hl)) # ADC (HL)
          else add_with_carry(@accumulator) # $8F, ADC A
          end
        end

        def execute_row_9(opcode)
          case opcode
          when 0x90 then subtract(@register_b) # SUB B
          when 0x91 then subtract(@register_c) # SUB C
          when 0x92 then subtract(@register_d) # SUB D
          when 0x93 then subtract(@register_e) # SUB E
          when 0x94 then subtract(@register_h) # SUB H
          when 0x95 then subtract(@register_l) # SUB L
          when 0x96 then subtract(@bus.read(address_in_hl)) # SUB (HL)
          when 0x97 then subtract(@accumulator) # SUB A
          when 0x98 then subtract_with_carry(@register_b) # SBC B
          when 0x99 then subtract_with_carry(@register_c) # SBC C
          when 0x9A then subtract_with_carry(@register_d) # SBC D
          when 0x9B then subtract_with_carry(@register_e) # SBC E
          when 0x9C then subtract_with_carry(@register_h) # SBC H
          when 0x9D then subtract_with_carry(@register_l) # SBC L
          when 0x9E then subtract_with_carry(@bus.read(address_in_hl)) # SBC (HL)
          else subtract_with_carry(@accumulator) # $9F, SBC A
          end
        end

        def execute_row_a(opcode)
          case opcode
          when 0xA0 then and_with(@register_b) # AND B
          when 0xA1 then and_with(@register_c) # AND C
          when 0xA2 then and_with(@register_d) # AND D
          when 0xA3 then and_with(@register_e) # AND E
          when 0xA4 then and_with(@register_h) # AND H
          when 0xA5 then and_with(@register_l) # AND L
          when 0xA6 then and_with(@bus.read(address_in_hl)) # AND (HL)
          when 0xA7 then and_with(@accumulator) # AND A
          when 0xA8 then exclusive_or_with(@register_b) # XOR B
          when 0xA9 then exclusive_or_with(@register_c) # XOR C
          when 0xAA then exclusive_or_with(@register_d) # XOR D
          when 0xAB then exclusive_or_with(@register_e) # XOR E
          when 0xAC then exclusive_or_with(@register_h) # XOR H
          when 0xAD then exclusive_or_with(@register_l) # XOR L
          when 0xAE then exclusive_or_with(@bus.read(address_in_hl)) # XOR (HL)
          else exclusive_or_with(@accumulator) # $AF, XOR A
          end
        end

        def execute_row_b(opcode)
          case opcode
          when 0xB0 then or_with(@register_b) # OR B
          when 0xB1 then or_with(@register_c) # OR C
          when 0xB2 then or_with(@register_d) # OR D
          when 0xB3 then or_with(@register_e) # OR E
          when 0xB4 then or_with(@register_h) # OR H
          when 0xB5 then or_with(@register_l) # OR L
          when 0xB6 then or_with(@bus.read(address_in_hl)) # OR (HL)
          when 0xB7 then or_with(@accumulator) # OR A
          when 0xB8 then compare(@register_b) # CP B
          when 0xB9 then compare(@register_c) # CP C
          when 0xBA then compare(@register_d) # CP D
          when 0xBB then compare(@register_e) # CP E
          when 0xBC then compare(@register_h) # CP H
          when 0xBD then compare(@register_l) # CP L
          when 0xBE then compare(@bus.read(address_in_hl)) # CP (HL)
          else compare(@accumulator) # $BF, CP A
          end
        end

        def execute_row_c(opcode)
          case opcode
          when 0xC0 then return_if(!@flags.zero?) # RET NZ
          when 0xC1 then load_bc(pop_word) # POP BC
          when 0xC2 then jump_if(!@flags.zero?) # JP NZ, nn
          when 0xC3 then jump(fetch_word) # JP nn
          when 0xC4 then call_if(!@flags.zero?) # CALL NZ, nn
          when 0xC5 then push(@register_b, @register_c) # PUSH BC
          when 0xC6 then add(fetch_byte) # ADD n
          when 0xC7 then call(0x00) # RST $00
          when 0xC8 then return_if(@flags.zero?) # RET Z
          when 0xC9 then return_from_call # RET
          when 0xCA then jump_if(@flags.zero?) # JP Z, nn
          when 0xCB then execute_prefixed(fetch_byte) # the prefix of the second table
          when 0xCC then call_if(@flags.zero?) # CALL Z, nn
          when 0xCD then call(fetch_word) # CALL nn
          when 0xCE then add_with_carry(fetch_byte) # ADC n
          else call(0x08) # $CF, RST $08
          end
        end

        def execute_row_d(opcode)
          case opcode
          when 0xD0 then return_if(!@flags.carry?) # RET NC
          when 0xD1 then load_de(pop_word) # POP DE
          when 0xD2 then jump_if(!@flags.carry?) # JP NC, nn
          when 0xD4 then call_if(!@flags.carry?) # CALL NC, nn
          when 0xD5 then push(@register_d, @register_e) # PUSH DE
          when 0xD6 then subtract(fetch_byte) # SUB n
          when 0xD7 then call(0x10) # RST $10
          when 0xD8 then return_if(@flags.carry?) # RET C
          when 0xD9 then return_from_interrupt # RETI
          when 0xDA then jump_if(@flags.carry?) # JP C, nn
          when 0xDC then call_if(@flags.carry?) # CALL C, nn
          when 0xDE then subtract_with_carry(fetch_byte) # SBC n
          when 0xDF then call(0x18) # RST $18
          else lock_up(opcode) # $D3, $DB and $DD, undefined
          end
        end

        def execute_row_e(opcode)
          case opcode
          when 0xE0 then @bus.write(address_in_high_page(fetch_byte), @accumulator) # LDH (n), A
          when 0xE1 then load_hl(pop_word) # POP HL
          when 0xE2 then @bus.write(address_in_high_page(@register_c), @accumulator) # LDH (C), A
          when 0xE5 then push(@register_h, @register_l) # PUSH HL
          when 0xE6 then and_with(fetch_byte) # AND n
          when 0xE7 then call(0x20) # RST $20
          when 0xE8 then add_to_stack_pointer # ADD SP, e
          when 0xE9 then @program_counter = address_in_hl # JP HL
          when 0xEA then @bus.write(fetch_word, @accumulator) # LD (nn), A
          when 0xEE then exclusive_or_with(fetch_byte) # XOR n
          when 0xEF then call(0x28) # RST $28
          else lock_up(opcode) # $E3, $E4, $EB, $EC and $ED, undefined
          end
        end

        def execute_row_f(opcode)
          case opcode
          when 0xF0 then @accumulator = @bus.read(address_in_high_page(fetch_byte)) # LDH A, (n)
          when 0xF1 then load_af(pop_word) # POP AF
          when 0xF2 then @accumulator = @bus.read(address_in_high_page(@register_c)) # LDH A, (C)
          when 0xF3 then disable_interrupts # DI
          when 0xF5 then push(@accumulator, @flags.to_byte) # PUSH AF
          when 0xF6 then or_with(fetch_byte) # OR n
          when 0xF7 then call(0x30) # RST $30
          when 0xF8 then load_hl_from_adjusted_stack_pointer # LD HL, SP+e
          when 0xF9 then load_stack_pointer_from_hl # LD SP, HL
          when 0xFA then @accumulator = @bus.read(fetch_word) # LD A, (nn)
          when 0xFB then start_enabling_interrupts # EI
          when 0xFE then compare(fetch_byte) # CP n
          when 0xFF then call(0x38) # RST $38
          else lock_up(opcode) # $F4, $FC and $FD, undefined
          end
        end
      end
    end
  end
end
