# frozen_string_literal: true

require_relative 'gbc/version'

module Ruby
  # A Game Boy and Game Boy Color emulator. This file loads every component of the core, in dependency order; the
  # frontends are never loaded from here (docs/architecture.md, Layout and loading).
  module Gbc
    # The unit of every memory size, in bytes: `8 * KIBIBYTE` is the 8 KiB of the documentation.
    KIBIBYTE = 1_024

    # A time that no run reaches, and that is still a small Integer for Ruby: more than 30 000 years of dots.
    NEVER = (2**62) - 1
  end
end

require_relative 'gbc/error'
require_relative 'gbc/bits'
require_relative 'gbc/cartridge'
require_relative 'gbc/mappers'
require_relative 'gbc/bus'
require_relative 'gbc/interrupt_controller'
require_relative 'gbc/system_counter'
require_relative 'gbc/timer'
require_relative 'gbc/serial'
require_relative 'gbc/apu'
require_relative 'gbc/joypad'
require_relative 'gbc/joypad/script'
require_relative 'gbc/ppu'
require_relative 'gbc/oam_dma'
require_relative 'gbc/cpu'
require_relative 'gbc/dmg'
require_relative 'gbc/dmg/boot_logo'
require_relative 'gbc/cgb'
require_relative 'gbc/models'
require_relative 'gbc/boot_rom'
require_relative 'gbc/start'
require_relative 'gbc/console'
require_relative 'gbc/debug/tracer'
require_relative 'gbc/debug/stepper'
