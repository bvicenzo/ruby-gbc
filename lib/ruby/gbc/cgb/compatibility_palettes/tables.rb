# frozen_string_literal: true

# The data of this file comes from SameBoy, under the Expat License:
#
# Copyright (c) 2015-2026 Lior Halphon
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

module Ruby
  module Gbc
    module Cgb
      class CompatibilityPalettes
        # The palettes that the boot ROM of the Color has for the games of the original, and which game gets which. They
        # come from the open boot ROM of SameBoy, which has those of the real one
        # (https://github.com/LIJI32/SameBoy/blob/master/BootROMs/cgb_boot.asm). The notice at the top is its licence.
        module Tables
          # Each row has 4 colours, from the one of the colour number 0. The real ROM overlaps some of its palettes to save
          # room, and here those are the last three rows.
          ROWS = [
            [0x7FFF, 0x32BF, 0x00D0, 0x0000],
            [0x639F, 0x4279, 0x15B0, 0x04CB],
            [0x7FFF, 0x6E31, 0x454A, 0x0000],
            [0x7FFF, 0x1BEF, 0x0200, 0x0000],
            [0x7FFF, 0x421F, 0x1CF2, 0x0000],
            [0x7FFF, 0x5294, 0x294A, 0x0000],
            [0x7FFF, 0x03FF, 0x012F, 0x0000],
            [0x7FFF, 0x03EF, 0x01D6, 0x0000],
            [0x7FFF, 0x42B5, 0x3DC8, 0x0000],
            [0x7E74, 0x03FF, 0x0180, 0x0000],
            [0x67FF, 0x77AC, 0x1A13, 0x2D6B],
            [0x7ED6, 0x4BFF, 0x2175, 0x0000],
            [0x53FF, 0x4A5F, 0x7E52, 0x0000],
            [0x4FFF, 0x7ED2, 0x3A4C, 0x1CE0],
            [0x03ED, 0x7FFF, 0x255F, 0x0000],
            [0x036A, 0x021F, 0x03FF, 0x7FFF],
            [0x7FFF, 0x01DF, 0x0112, 0x0000],
            [0x231F, 0x035F, 0x00F2, 0x0009],
            [0x7FFF, 0x03EA, 0x011F, 0x0000],
            [0x299F, 0x001A, 0x000C, 0x0000],
            [0x7FFF, 0x027F, 0x001F, 0x0000],
            [0x7FFF, 0x03E0, 0x0206, 0x0120],
            [0x7FFF, 0x7EEB, 0x001F, 0x7C00],
            [0x7FFF, 0x3FFF, 0x7E00, 0x001F],
            [0x7FFF, 0x03FF, 0x001F, 0x0000],
            [0x03FF, 0x001F, 0x000C, 0x0000],
            [0x7FFF, 0x033F, 0x0193, 0x0000],
            [0x0000, 0x4200, 0x037F, 0x7FFF],
            [0x7FFF, 0x7E8C, 0x7C00, 0x0000],
            [0x7FFF, 0x1BEF, 0x6180, 0x0000],
            [0x0000, 0x7FFF, 0x421F, 0x1CF2],
            [0x7FFF, 0x7FFF, 0x7E8C, 0x7C00],
            [0x7C00, 0x7FFF, 0x3FFF, 0x7E00]
          ].freeze

          # The rows for the first palette of the objects, for their second, and for the background. In the comments
          # are the numbers of the sets.
          SETS = [
            [4, 4, 29], # 0
            [18, 18, 18], # 1
            [20, 20, 20], # 2
            [24, 24, 24], # 3
            [9, 9, 9], # 4
            [0, 0, 0], # 5
            [27, 27, 27], # 6
            [5, 5, 5], # 7
            [12, 12, 12], # 8
            [26, 26, 26], # 9
            [16, 8, 8], # 10
            [4, 28, 28], # 11
            [4, 2, 2], # 12
            [3, 4, 4], # 13
            [4, 29, 29], # 14
            [28, 4, 28], # 15
            [2, 17, 2], # 16
            [16, 16, 8], # 17
            [4, 4, 7], # 18
            [4, 4, 18], # 19
            [4, 4, 20], # 20
            [19, 19, 9], # 21
            [30, 30, 11], # 22
            [17, 17, 2], # 23
            [4, 4, 2], # 24
            [4, 4, 3], # 25
            [28, 28, 0], # 26
            [3, 3, 0], # 27
            [0, 0, 1], # 28
            [18, 22, 18], # 29
            [20, 22, 20], # 30
            [24, 22, 24], # 31
            [16, 22, 8], # 32
            [17, 4, 13], # 33
            [31, 0, 14], # 34
            [31, 4, 15], # 35
            [19, 32, 9], # 36
            [16, 28, 10], # 37
            [4, 23, 28], # 38
            [17, 22, 2], # 39
            [4, 0, 2], # 40
            [4, 28, 3], # 41
            [28, 3, 0], # 42
            [3, 28, 4], # 43
            [21, 28, 4], # 44
            [3, 28, 0], # 45
            [25, 3, 28], # 46
            [0, 28, 8], # 47
            [4, 3, 28], # 48
            [28, 3, 6], # 49
            [4, 28, 29] # 50
          ].freeze

          # The number of a set, by the checksum of the title. In the comments are games that have it. For the others the
          # source knows none.
          BY_CHECKSUM = {
            0x88 => 4, # ALLEY WAY
            0x16 => 5, # YAKUMAN
            0x36 => 35, # BASEBALL, (Game and Watch 2)
            0xD1 => 34, # TENNIS
            0xDB => 3, # TETRIS
            0xF2 => 31, # QIX
            0x3C => 15, # DR.MARIO
            0x8C => 10, # RADARMISSION
            0x92 => 5, # F1RACE
            0x3D => 19, # YOSSY NO TAMAGO
            0x5C => 36,
            0x58 => 7, # X
            0xC9 => 37, # MARIOLAND2
            0x3E => 30, # YOSSY NO COOKIE
            0x70 => 44, # ZELDA
            0x1D => 21,
            0x59 => 32,
            0x69 => 31, # TETRIS FLASH
            0x19 => 20, # DONKEY KONG
            0x35 => 5, # MARIO'S PICROSS
            0xA8 => 33,
            0x14 => 13, # POKEMON RED, (GAMEBOYCAMERA G)
            0xAA => 14, # POKEMON GREEN
            0x75 => 5, # PICROSS 2
            0x95 => 29, # YOSSY NO PANEPON
            0x99 => 5, # KIRAKIRA KIDS
            0x34 => 18, # GAMEBOY GALLERY
            0x6F => 9, # POCKETCAMERA
            0x15 => 3,
            0xFF => 2, # BALLOON KID
            0x97 => 26, # KINGOFTHEZOO
            0x4B => 25, # DMG FOOTBALL
            0x90 => 25, # WORLD CUP
            0x17 => 41, # OTHELLO
            0x10 => 42, # SUPER RC PRO-AM
            0x39 => 26, # DYNABLASTER
            0xF7 => 45, # BOY AND BLOB GB2
            0xF6 => 42, # MEGAMAN
            0xA2 => 45, # STAR WARS-NOA
            0x49 => 36,
            0x4E => 38, # WAVERACE
            0x43 => 26,
            0x68 => 42, # LOLO2
            0xE0 => 30, # YOSHI'S COOKIE
            0x8B => 41, # MYSTIC QUEST
            0xF0 => 34,
            0xCE => 34, # TOPRANKINGTENNIS
            0x0C => 5, # MANSELL
            0x29 => 42, # MEGAMAN3
            0xE8 => 6, # SPACE INVADERS
            0xB7 => 5, # GAME&WATCH
            0x86 => 33, # DONKEYKONGLAND95
            0x9A => 25, # ASTEROIDS/MISCMD
            0x52 => 42, # STREET FIGHTER 2
            0x01 => 42, # DEFENDER/JOUST
            0x9D => 40, # KILLERINSTINCT95
            0x71 => 2, # TETRIS BLAST
            0x9C => 16, # PINOCCHIO
            0xBD => 25,
            0x5D => 42, # BA.TOSHINDEN
            0x6D => 42, # NETTOU KOF 95
            0x67 => 5,
            0x3F => 0, # TETRIS PLUS
            0x6B => 39 # DONKEYKONGLAND 3
          }.freeze

          # The same for the checksums that more than one game has. Their fourth letter tells one from the other.
          BY_CHECKSUM_AND_LETTER = {
            0xB3 => {
              'B' => 36,
              'U' => 17, # MOGURANYA
              'R' => 29 # TETRIS ATTACK
            },
            0x46 => {
              'E' => 22, # SUPER MARIOLAND
              'R' => 46
            },
            0x28 => {
              'F' => 25, # GOLF
              'A' => 6 # GALAGA&GALAXIAN
            },
            0xA5 => {
              'A' => 6, # SOLARSTRIKER
              'R' => 27 # BT2RAGNAROKWORLD
            },
            0xC6 => {
              'A' => 32, # GBWARS
              ' ' => 0 # KEN GRIFFEY JR
            },
            0xD3 => {
              'R' => 12, # KAERUNOTAMENI
              'I' => 47
            },
            0x27 => {
              'B' => 36,
              'N' => 41 # MAGNETIC SOCCER
            },
            0x61 => {
              'E' => 11, # POKEMON BLUE
              'A' => 41 # VEGAS STAKES
            },
            0x18 => {
              'K' => 39, # DONKEYKONGLAND
              'I' => 0
            },
            0x66 => {
              'E' => 18, # GAMEBOY GALLERY2
              'L' => 0 # MILLI/CENTI/PEDE
            },
            0x6A => {
              'K' => 39, # DONKEYKONGLAND 2
              'I' => 19 # MARIO & YOSHI
            },
            0xBF => {
              ' ' => 24, # KID ICARUS
              'C' => 34 # SOCCER
            },
            0x0D => {
              'R' => 31, # TETRIS2
              'E' => 23 # POKEBOM
            },
            0xF4 => {
              '-' => 50,
              ' ' => 18 # G&W GALLERY
            }
          }.freeze

          # The number of a set, by the buttons that who plays holds while the logo is on the screen.
          BY_BUTTONS = {
            'right' => 1,
            'right+a' => 0,
            'right+b' => 6,
            'left' => 48,
            'left+a' => 40,
            'left+b' => 7,
            'up' => 5,
            'up+a' => 43,
            'up+b' => 28,
            'down' => 8,
            'down+a' => 3,
            'down+b' => 49
          }.freeze
        end
      end
    end
  end
end
