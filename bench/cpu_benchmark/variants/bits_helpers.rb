# frozen_string_literal: true

# The arithmetic of bytes and words through helpers with names, everywhere but in the two tables of opcodes.
module Ruby
  module Gbc
    module Bits
      def self.high_byte(word) = word >> 8

      def self.combine_bytes(high, low) = (high << 8) | low
    end
  end
end

word_wrap = { /\(([^()]+)\) & Bits::WORD_MASK/ => 'Bits.wrap_to_word(\1)' }
byte_wrap = { /\(([^()]+)\) & Bits::BYTE_MASK/ => 'Bits.wrap_to_byte(\1)' }
low_byte = { /(@?\w+) & Bits::BYTE_MASK/ => 'Bits.wrap_to_byte(\1)' }
high_byte = { /(@?\w+) >> 8/ => 'Bits.high_byte(\1)' }
two_bytes = { /\((@?\w+) << 8\) \| (@?\w+)/ => 'Bits.combine_bytes(\1, \2)' }

CpuBenchmark::SourceRewrite.load('cpu.rb', { **word_wrap, **low_byte, **high_byte, **two_bytes })
CpuBenchmark::SourceRewrite.load('cpu/loads.rb', { **word_wrap, **low_byte, **high_byte, **two_bytes })
CpuBenchmark::SourceRewrite.load('cpu/arithmetic.rb', { **word_wrap, **byte_wrap, **low_byte })
CpuBenchmark::SourceRewrite.load('cpu/control_flow.rb', { **word_wrap, **low_byte, **high_byte })
CpuBenchmark::SourceRewrite.load('cpu/rotations.rb', byte_wrap)
