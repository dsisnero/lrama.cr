module Lrama
  # Packed representation of upstream integer bitsets. Inputs are nonnegative
  # bit positions; enumeration and array conversions follow ascending bit order.
  module Bitmap
    # Mutable packed storage with independent algebra results and content-based
    # hashing. Remove a bitmap from Hash keys before mutating its contents.
    class Bitmap
      include Enumerable(Int32)

      @words : Array(UInt64)

      def initialize
        @words = [] of UInt64
      end

      def initialize(numbers : Array(Int32))
        maximum = numbers.max? || -1
        @words = Array.new(maximum < 0 ? 0 : maximum // 64 + 1, 0_u64)
        numbers.each { |number| self << number if number >= 0 }
      end

      protected def initialize(*, @words : Array(UInt64))
        trim
      end

      def includes?(position : Int32) : Bool
        return false if position < 0
        word = @words[position // 64]? || 0_u64
        (word & (1_u64 << (position % 64))) != 0
      end

      def [](position : Int32) : Bool
        includes?(position)
      end

      def []=(position : Int32, value : Bool) : Bool
        raise ArgumentError.new("Negative bitmap position: #{position}") if position < 0
        if value
          self << position
        else
          delete(position)
        end
        value
      end

      def <<(position : Int32) : self
        raise ArgumentError.new("Negative bitmap position: #{position}") if position < 0
        word_index = position // 64
        while @words.size <= word_index
          @words << 0_u64
        end
        @words[word_index] |= 1_u64 << (position % 64)
        self
      end

      def delete(position : Int32) : Bool
        return false unless includes?(position)
        @words[position // 64] &= ~(1_u64 << (position % 64))
        trim
        true
      end

      def clear : self
        @words.clear
        self
      end

      def empty? : Bool
        @words.empty?
      end

      def size : Int32
        @words.sum(&.popcount).to_i32
      end

      def each(& : Int32 ->) : Nil
        @words.each_with_index do |word, word_index|
          bits = word
          until bits == 0
            yield (word_index.to_i64 * 64 + bits.trailing_zeros_count).to_i32
            bits &= bits - 1
          end
        end
      end

      def |(other : self) : self
        words = Array.new(Math.max(@words.size, other.@words.size)) do |index|
          (@words[index]? || 0_u64) | (other.@words[index]? || 0_u64)
        end
        self.class.new(words: words)
      end

      def &(other : self) : self
        words = Array.new(Math.min(@words.size, other.@words.size)) do |index|
          @words[index] & other.@words[index]
        end
        self.class.new(words: words)
      end

      def ==(other : self) : Bool
        @words == other.@words
      end

      def hash(hasher)
        @words.hash(hasher)
      end

      def dup : self
        self.class.new(words: @words.dup)
      end

      private def trim : Nil
        while @words.last? == 0_u64
          @words.pop
        end
      end
    end

    # Negative shifts of Ruby's singleton bit produce an empty bitmap.
    def self.from_integer(number : Int32) : Bitmap
      return Bitmap.new if number < 0
      Bitmap.new([number])
    end

    def self.from_array(numbers : Array(Int32)) : Bitmap
      Bitmap.new(numbers)
    end

    def self.to_array(bitmap : Bitmap) : Array(Int32)
      bitmap.to_a
    end

    # Snapshot before yielding, matching the immutable source integer bitmap.
    def self.any?(bitmap : Bitmap, & : Int32 ->) : Bool
      bitmap.dup.any? { |position| yield position }
    end

    def self.to_bool_array(bitmap : Bitmap, size : Int32) : Array(Bool)
      Array.new(size) { |index| bitmap.includes?(index) }
    end
  end
end
