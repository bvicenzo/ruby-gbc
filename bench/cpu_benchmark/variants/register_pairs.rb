# frozen_string_literal: true

# BC, DE and HL kept as three numbers of 16 bits, and not as six of 8. An address in a pair costs less to take, and a
# register alone costs more.
writes = { /@register_([bcdehl]) = (.*?)(?= #|$)/ => 'write_\1(\2)' }
reads = {
  '@register_b' => '(@pair_bc >> 8)',
  '@register_c' => '(@pair_bc & 0xFF)',
  '@register_d' => '(@pair_de >> 8)',
  '@register_e' => '(@pair_de & 0xFF)',
  '@register_h' => '(@pair_hl >> 8)',
  '@register_l' => '(@pair_hl & 0xFF)'
}
starting_pairs = { /^(        )(load_registers\(registers\))/ => "\\1@pair_bc = @pair_de = @pair_hl = 0\n\\1\\2" }

CpuBenchmark::SourceRewrite.load('cpu.rb', { **starting_pairs, **writes, **reads })
CpuBenchmark::SourceRewrite.load('cpu/dispatch.rb', { **writes, **reads })
CpuBenchmark::SourceRewrite.load('cpu/prefixed_dispatch.rb', { **writes, **reads })

module Ruby
  module Gbc
    class Cpu
      module Loads
        private

        def address_in_bc = @pair_bc
        def address_in_de = @pair_de
        def address_in_hl = @pair_hl

        def load_bc(word)
          @pair_bc = word
        end

        def load_de(word)
          @pair_de = word
        end

        def load_hl(word)
          @pair_hl = word
        end

        def write_b(byte)
          @pair_bc = (byte << 8) | (@pair_bc & 0xFF)
        end

        def write_c(byte)
          @pair_bc = (@pair_bc & 0xFF00) | byte
        end

        def write_d(byte)
          @pair_de = (byte << 8) | (@pair_de & 0xFF)
        end

        def write_e(byte)
          @pair_de = (@pair_de & 0xFF00) | byte
        end

        def write_h(byte)
          @pair_hl = (byte << 8) | (@pair_hl & 0xFF)
        end

        def write_l(byte)
          @pair_hl = (@pair_hl & 0xFF00) | byte
        end
      end
    end
  end
end
