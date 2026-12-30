module Lrama
  class Grammar
    module Inline
      # Semantic operands survive subsequent expansions without parsing generated
      # C. User text and its source location stay separate from generated storage.
      class Operand
        NATIVE_VALUE_TYPES = %w[Bool Char Float32 Float64 Int32 Int64 String Symbol]

        getter reference : Reference?
        getter local : String?
        getter tag : Lexer::Token::Tag?
        getter? whole : Bool
        getter? location : Bool
        getter? zero : Bool
        getter conversion : Lexer::Token::Tag?
        # Source stack-index references follow a plain forward's value slot;
        # implicit defaults retain expansion-end indexing.
        getter? forwarded : Bool

        def initialize(@reference : Reference? = nil, @local : String? = nil, @tag : Lexer::Token::Tag? = nil, @whole : Bool = false, @location : Bool = false, @zero : Bool = false, @conversion : Lexer::Token::Tag? = nil, @forwarded : Bool = false)
        end

        def self.zero_value(tag : Lexer::Token::Tag?)
          new(tag: tag, zero: true)
        end

        def self.location_slot(index : Int32)
          new(Reference.new(type: :at, index: index, number: index, first_column: 0, last_column: 0), location: true)
        end

        def self.local_location(name : String)
          new(local: name, location: true)
        end

        def self.slot(index : Int32, tag : Lexer::Token::Tag? = nil, forwarded : Bool = false)
          new(Reference.new(type: :dollar, index: index, number: index, first_column: 0, last_column: 0), tag: tag, whole: true, forwarded: forwarded)
        end

        def whole_value
          Operand.new(@reference, @local, @tag, whole: true, conversion: @conversion, forwarded: @forwarded)
        end

        def to_c : String
          raise "A whole zero value requires initialized storage" if @zero
          if local = @local
            return @location || @whole || !@tag ? "(#{local})" : "(#{local}.#{@tag.try(&.member)})"
          end
          ref = @reference || raise "Missing inline operand"
          return "(yyvsp[1 + $:#{ref.index}])" if @whole
          marker = {dollar: "$", at: "@", index: "$:"}[ref.type]
          tag = ref.ex_tag
          "#{marker}#{tag.try(&.s_value)}#{ref.name || ref.index || ref.number}"
        end

        def rewrite(index : Int32, size : Int32, replacement : Operand, location : Operand? = nil) : Operand
          ref = @reference
          return self unless ref && (position = ref.index) && position > index
          if position == index + 1
            if value = replace_inline_reference(ref, replacement)
              return value
            end
          end
          if position == index + 1 && ref.type == :at
            return location if location
            raise "Inline logical locations require structured location transport" if size != 1
          end
          shifted = ref.dup
          shifted.index = position + size - 1
          shifted.number = shifted.index
          Operand.new(shifted, tag: @tag, whole: @whole, location: @location, conversion: @conversion, forwarded: @forwarded)
        end

        private def replace_inline_reference(ref, replacement) : Operand?
          case ref.type
          when :dollar
            replace_value(ref, replacement)
          when :index
            return unless replacement.forwarded?
            shifted = ref.dup
            shifted.index = shifted.number = replacement.reference.try(&.index) || ref.index
            Operand.new(shifted, tag: @tag, whole: @whole, location: @location, conversion: @conversion, forwarded: @forwarded)
          end
        end

        private def replace_value(ref, replacement) : Operand?
          if replacement.local
            return Operand.new(local: replacement.local, tag: ref.ex_tag.as?(Lexer::Token::Tag) || replacement.tag, whole: @whole, conversion: @conversion, forwarded: @forwarded)
          end
          if target = replacement.reference
            forwarded = ref.dup
            forwarded.index = forwarded.number = target.index
            forwarded.ex_tag ||= replacement.tag
            Operand.new(forwarded, whole: @whole, conversion: @conversion, forwarded: @forwarded)
          end
        end
      end

      # A pure logical range calculation. Definitions can be replayed in a
      # different reduction without copying a user's action or its side effects.
      class LocationRange
        getter previous : Operand
        getter components : Array(Operand)

        def initialize(@previous : Operand, @components : Array(Operand))
        end

        def self.for_range(index : Int32, size : Int32, previous : Operand = Operand.location_slot(index))
          new(previous, Array.new(size) { |offset| Operand.location_slot(index + offset + 1) })
        end

        def operands
          [@previous] + @components
        end

        def rewrite(index, size, value, location)
          LocationRange.new(@previous.rewrite(index, size, value, location), @components.map(&.rewrite(index, size, value, location)))
        end

        def to_c(target : String)
          " { YYLTYPE rhs[] = { #{operands.map(&.to_c).join(", ")} }; YYLLOC_DEFAULT(#{target}, rhs, #{@components.size}); } "
        end

        def render_crystal(& : Operand -> String) : String
          if @components.empty?
            "(#{yield(@previous)}).try { |previous| Lrama::Runtime::Location.new(previous.last_line, previous.last_column, previous.last_line, previous.last_column) }"
          else
            "Lrama::Runtime::Location.merge(#{yield(@components.first)}, #{yield(@components.last)})"
          end
        end
      end

      record LocationDefinition, name : String, range : LocationRange do
        def rewrite(index, size, value, location)
          LocationDefinition.new(name, range.rewrite(index, size, value, location))
        end

        def to_c
          " YYLTYPE #{name};" + range.to_c(name)
        end
      end

      class Text
        getter pieces : Array(String | Operand)
        getter location : Lexer::Location?

        def initialize(@pieces : Array(String | Operand), @location : Lexer::Location? = nil)
        end

        def self.capture(code : Lexer::Token::UserCode, symbols : Array(Node::RuleRhs::Rhs), lhs_name : String?, lhs_alias : String? = nil, position : Int32 = symbols.size + 1)
          pieces = [] of String | Operand
          cursor = 0
          code.references.each do |original|
            ref = original.dup
            if name = ref.name
              if name == "$" || name == lhs_name || name == lhs_alias
                ref.name = "$"
              else
                ref.name = nil
                ref.index = ref.number = named_position(code, ref, symbols, name)
              end
            else
              ref.index ||= ref.number
            end
            if ref.type != :at && (index = ref.index) && index >= position
              code.invalid_ref(ref, "Can not refer following component. #{index} >= #{position}.")
            end
            pieces << code.s_value[cursor...ref.first_column]
            pieces << Operand.new(ref)
            cursor = ref.last_column
          end
          pieces << code.s_value[cursor..]
          new(pieces, code.location)
        end

        private def self.named_position(code, ref, symbols, name)
          candidates = symbols.each_with_index.select do |symbol, _|
            case symbol
            when Node::RuleRhs::ValueNode
              symbol.name == name || symbol.alias_name == name
            when Node::RuleRhs::Action
              symbol.alias_name == name
            else
              false
            end
          end.to_a
          code.invalid_ref(ref, "Referring symbol `#{name}` is duplicated.") if candidates.size > 1
          candidate = candidates.first? || code.invalid_ref(ref, "Referring symbol `#{name}` is not found.")
          candidate[1] + 1
        end

        def rewrite(& : Operand -> Operand)
          Text.new(@pieces.map { |piece| piece.is_a?(Operand) ? yield(piece) : piece }, @location)
        end

        def render(& : Operand -> String) : String
          String.build do |output|
            @pieces.each { |piece| output << (piece.is_a?(Operand) ? yield(piece) : piece) }
          end
        end

        def to_c : String
          render(&.to_c)
        end

        def inline_to_c(caller_line : Int32? = nil) : String
          text = to_c
          line = @location.try(&.first_line)
          return text if text.empty? || !line
          "\n#line #{line}\n#{text}\n#line #{caller_line || line}\n"
        end
      end

      class Prefix
        getter last : Int32
        getter local : String
        getter initial : Operand?
        getter body : Text
        getter location_definition : LocationDefinition?
        getter? binds_value : Bool

        def initialize(@last : Int32, @local : String, @initial : Operand?, @body : Text, @location_definition : LocationDefinition? = nil, @binds_value : Bool = true)
        end

        def rewrite(index : Int32, size : Int32, replacement : Operand, location : Operand? = nil)
          Prefix.new(last > index ? last + size - 1 : last, local,
            initial.try(&.rewrite(index, size, replacement, location)),
            body.rewrite(&.rewrite(index, size, replacement, location)),
            location_definition.try(&.rewrite(index, size, replacement, location)), binds_value?)
        end
      end

      class Program
        getter prefixes : Array(Prefix)
        getter body : Text
        getter initial : Operand?
        getter default_location : LocationRange?
        getter location_setup : Array(LocationDefinition)

        def initialize(@prefixes : Array(Prefix), @body : Text, @initial : Operand? = nil, @default_location : LocationRange? = nil, @location_setup = [] of LocationDefinition, @inline_body : Bool = false, @caller_line : Int32? = nil)
        end

        def expand(index : Int32, size : Int32, prefix : Prefix?, value : Operand, default_value : Bool = true, location : Operand? = nil)
          before, after = @prefixes.partition { |previous| previous.last <= index }
          rewritten = after.map(&.rewrite(index, size, value, location))
          body = @body.rewrite(&.rewrite(index, size, value, location))
          initial = @initial.try(&.rewrite(index, size, value, location))
          initial ||= value.whole_value if default_value && index == 0
          Program.new(before + (prefix ? [prefix] : [] of Prefix) + rewritten, body, initial,
            @default_location.try(&.rewrite(index, size, value, location)), @location_setup.map(&.rewrite(index, size, value, location)), @inline_body, @caller_line)
        end

        def to_c : String
          String.build do |output|
            @location_setup.each { |definition| output << definition.to_c }
            @prefixes.each do |prefix|
              if definition = prefix.location_definition
                output << definition.to_c
              end
              if prefix.binds_value?
                output << " YYSTYPE #{prefix.local};"
                if initial = prefix.initial
                  output << initial_value_to_c(prefix.local, initial)
                else
                  output << " { static YYSTYPE yyzero; #{prefix.local} = yyzero; }"
                end
              end
              output << " { " << prefix.body.inline_to_c(@body.location.try(&.first_line)) << " } "
            end
            if initial = @initial
              output << initial_value_to_c("yyval", initial)
            end
            if location = @default_location
              output << location.to_c("@$")
            end
            output << (@inline_body ? @body.inline_to_c(@caller_line) : @body.to_c)
          end
        end

        private def initial_value_to_c(target : String, initial : Operand) : String
          if initial.zero?
            " { static YYSTYPE yyzero; #{target} = yyzero; } "
          else
            " #{target} = #{initial.to_c}; "
          end
        end

        def operands : Array(Operand)
          texts = @prefixes.map(&.body) + [@body]
          found = texts.flat_map(&.pieces.select(Operand))
          if initial = @initial
            found << initial
          end
          @prefixes.each do |prefix|
            if initial = prefix.initial
              found << initial
            end
            if definition = prefix.location_definition
              found.concat(definition.range.operands)
            end
          end
          if location = @default_location
            found.concat(location.operands)
          end
          @location_setup.each { |definition| found.concat(definition.range.operands) }
          found
        end

        def previous_location(index : Int32)
          @prefixes.reverse_each do |prefix|
            if prefix.last == index && (definition = prefix.location_definition)
              return Operand.local_location(definition.name)
            end
          end
          Operand.location_slot(index)
        end

        def location_dependencies(operand : Operand) : Array(LocationDefinition)
          needed = Set(String).new
          if name = operand.local
            needed << name
          end
          definitions = @location_setup + @prefixes.compact_map(&.location_definition)
          selected = [] of LocationDefinition
          definitions.reverse_each do |definition|
            next unless needed.includes?(definition.name)
            needed.delete(definition.name)
            selected << definition
            definition.range.operands.each do |part|
              if name = part.local
                needed << name
              end
            end
          end
          selected.reverse
        end

        def with_location_setup(definitions : Array(LocationDefinition))
          Program.new(@prefixes, @body, @initial, @default_location, (definitions + @location_setup).uniq(&.name), @inline_body, @caller_line)
        end

        def validate_tags!(rule_name : String, location : Lexer::Location)
          texts = @prefixes.map(&.body) + [@body]
          texts.each do |text|
            text.pieces.each do |piece|
              if piece.is_a?(Operand) && piece.local && !piece.location? && !piece.whole? && !piece.tag
                raise location.generate_error_message("Tag is not specified for inline rule '#{rule_name}'")
              end
            end
          end
        end

        def render_crystal(& : Operand -> String) : String
          String.build do |output|
            @location_setup.each { |definition| output << "#{definition.name} = #{definition.range.render_crystal { |operand| yield(operand) }}\n" }
            @prefixes.each do |prefix|
              if definition = prefix.location_definition
                output << "#{definition.name} = #{definition.range.render_crystal { |operand| yield(operand) }}\n"
              end
              initial = prefix.initial
              output << "#{prefix.local} = #{initial ? yield(initial) : "nil"}\n" if prefix.binds_value?
              output << prefix.body.render { |operand| yield(operand) } << "\n"
            end
            output << "result = #{yield(@initial.as(Operand))}\n" if @initial
            if location = @default_location
              output << "location = #{location.render_crystal { |operand| yield(operand) }}\n"
            end
            output << @body.render { |operand| yield(operand) }
          end
        end
      end

      class PlannedCode < Lexer::Token::UserCode
        getter program : Program

        def initialize(@program : Program, location : Lexer::Location?)
          super(@program.to_c, location: location)
        end
      end

      # Alternatives preserve this node's identity when their prefix is shared.
      # Ordinary user midrules remain distinct nodes/reductions.
      class StackAction < Node::RuleRhs::Action
      end
    end
  end
end
