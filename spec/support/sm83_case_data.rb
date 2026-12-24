# frozen_string_literal: true

require 'json'
require 'tempfile'

# Builds small sm83 cases, as their files write them, so that a spec does not need the real ones.
module Sm83CaseData
  ZEROS = { pc: 0, sp: 0, a: 0, b: 0, c: 0, d: 0, e: 0, f: 0, h: 0, l: 0, ime: 0 }.freeze

  # The state before or after an instruction. The registers that are not given are zero, and so is `ime`, which is 1
  # when the interrupts are enabled. `ram` is a list of pairs, each an address and its byte.
  def self.state(ram: [], **registers) = { **ZEROS, **registers, ram: }

  # A temporary file with some cases that have only a name, which is their position. Whoever asks for it deletes it.
  def self.write_cases(count)
    Tempfile.create('sm83.json').tap do |file|
      file.write(JSON.generate(Array.new(count) { |position| { name: position } }))
      file.close
    end
  end
end
