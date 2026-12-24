# frozen_string_literal: true

# Builds the state before or after an instruction as the sm83 cases write it, so that a spec names only the parts it is
# about. The other registers are zero, and the memory is empty.
module Sm83State
  ZEROS = { pc: 0, sp: 0, a: 0, b: 0, c: 0, d: 0, e: 0, f: 0, h: 0, l: 0 }.freeze

  # `ram` is a list of pairs, each an address and its byte.
  def self.build(ram: [], **registers) = { **ZEROS, **registers, ram: }
end
