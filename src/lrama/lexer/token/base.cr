require "../../parse_error"

module Lrama
  class Lexer
    module Token
      class Base
        getter s_value : String
        getter location : Location?
        getter errors : Array(String)
        property alias_name : String?
        property referred : Bool?

        def initialize(@s_value : String, @location : Location? = nil, @alias_name : String? = nil)
          @errors = [] of String
          @referred = nil
        end

        def referred? : Bool
          !!@referred
        end

        def loc : Location?
          location
        end

        # Native guard for consumers that require a real source occurrence.
        def location! : Location
          location || raise "Token has no source location"
        end

        # Native text-only consumers must not stringify integer token values.
        def text_value : String
          value = s_value
          return value if value.is_a?(String)
          raise "Token does not contain text"
        end

        def to_s(io : IO) : Nil
          io << "value: `" << s_value << "`, location: " << location
        end

        def referred_by?(string : String)
          s_value == string || alias_name == string
        end

        def ==(other : Base)
          self.class == other.class && s_value == other.s_value
        end

        def first_line
          location!.first_line
        end

        def first_column
          location!.first_column
        end

        def last_line
          location!.last_line
        end

        def last_column
          location!.last_column
        end

        def line
          first_line
        end

        def column : Int32
          first_column
        end

        def invalid_ref(ref : Grammar::Reference, message : String)
          location = location!.partial_location(ref.first_column, ref.last_column)
          raise ParseError.new(location.generate_error_message(message))
        end

        def validate
          true
        end
      end
    end
  end
end
