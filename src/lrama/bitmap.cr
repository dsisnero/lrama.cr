require "set"

module Lrama
  # Native set representation of upstream integer bitsets. Constructor inputs
  # are bit positions, and array conversions follow ascending bit order.
  module Bitmap
    alias Bitmap = Set(Int32)

    # Negative shifts of Ruby's singleton bit produce an empty bitmap.
    def self.from_integer(number : Int32) : Bitmap
      return Bitmap.new if number < 0
      Set{number}
    end

    def self.from_array(numbers : Array(Int32)) : Bitmap
      bitmap = Bitmap.new
      numbers.each do |number|
        bitmap << number if number >= 0
      end
      bitmap
    end

    def self.to_array(bitmap : Bitmap) : Array(Int32)
      bitmap.to_a.sort!
    end

    # Visit positions in ascending order and stop at the first truthy result.
    def self.any?(bitmap : Bitmap, & : Int32 ->) : Bool
      to_array(bitmap).any? { |position| yield position }
    end

    def self.to_bool_array(bitmap : Bitmap, size : Int32) : Array(Bool)
      Array.new(size) { |index| bitmap.includes?(index) }
    end
  end
end
