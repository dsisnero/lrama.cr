module Lrama
  module Runtime
    struct Location
      getter first_line : Int32
      getter first_column : Int32
      getter last_line : Int32
      getter last_column : Int32

      def initialize(
        @first_line : Int32,
        @first_column : Int32,
        @last_line : Int32,
        @last_column : Int32,
      )
      end

      def self.merge(first : Location?, last : Location?)
        return last unless first
        return first unless last

        Location.new(
          first_line: first.first_line,
          first_column: first.first_column,
          last_line: last.last_line,
          last_column: last.last_column
        )
      end

      def byte_range(source : String) : Range(Int32, Int32)?
        starts = self.class.line_starts(source)
        start_index = self.class.byte_index(source, starts, first_line, first_column)
        end_index = self.class.byte_index(source, starts, last_line, last_column)
        return unless start_index && end_index
        end_index = start_index if end_index < start_index
        start_index...end_index
      end

      def self.line_starts(source : String) : Array(Int32)
        starts = [0]
        source.to_slice.each_with_index do |byte, index|
          starts << index + 1 if byte == '\n'.ord
        end
        starts
      end

      def self.byte_index(source : String, starts : Array(Int32), line : Int32, column : Int32) : Int32?
        return if line < 1 || line > starts.size

        bytes = source.to_slice
        index = starts[line - 1]
        limit = line < starts.size ? starts[line] : bytes.size
        column = 1 if column < 1
        current_column = 1

        while index < limit && current_column < column
          byte = bytes[index]
          break if byte == '\n'.ord
          index += 1
          while index < limit && (bytes[index] & 0xc0) == 0x80
            index += 1
          end
          current_column += 1
        end

        index
      end
    end
  end
end
