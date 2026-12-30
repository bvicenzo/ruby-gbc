# frozen_string_literal: true

Point = Data.define(:x, :y)

# In a class made by `Data.define` and opened again, as `Cpu::Registers`, the program that Spinel compiles stops at
# `members` with a NameError. Ruby prints [:x, :y].
class Point
  NAMES = members
end

p Point::NAMES
