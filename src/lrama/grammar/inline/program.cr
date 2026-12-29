module Lrama
  class Grammar
    module Inline
      # Semantic operands survive subsequent expansions without parsing generated
      # C. User text and its source location stay separate from generated storage.
      class Operand
        getter reference : Reference?
        getter local : String?
        getter tag : Lexer::Token::Tag?
        getter? whole : Bool

        def initialize(@reference : Reference? = nil, @local : String? = nil, @tag : Lexer::Token::Tag? = nil, @whole : Bool = false)
        end

        def self.slot(index : Int32, tag : Lexer::Token::Tag? = nil)
          new(Reference.new(type: :dollar, index: index, number: index, first_column: 0, last_column: 0), tag: tag, whole: true)
        end

        def whole_value
          Operand.new(@reference, @local, @tag, whole: true)
        end

        def to_c : String
          if local = @local
            return @whole || !@tag ? "(#{local})" : "(#{local}.#{@tag.try(&.member)})"
          end
          ref = @reference || raise "Missing inline operand"
          return "(yyvsp[1 + $:#{ref.index}])" if @whole
          marker = {dollar: "$", at: "@", index: "$:"}[ref.type]
          tag = ref.ex_tag
          "#{marker}#{tag.try(&.s_value)}#{ref.name || ref.index || ref.number}"
        end

        def rewrite(index : Int32, size : Int32, replacement : Operand) : Operand
          ref = @reference
          return self unless ref && (position = ref.index) && position > index
          if position == index + 1 && ref.type == :dollar
            return Operand.new(local: replacement.local, tag: ref.ex_tag.as?(Lexer::Token::Tag) || replacement.tag, whole: @whole) if replacement.local
            if target = replacement.reference
              forwarded = ref.dup
              forwarded.index = forwarded.number = target.index
              forwarded.ex_tag ||= replacement.tag
              return Operand.new(forwarded, whole: @whole)
            end
          end
          raise "Inline logical locations require structured location transport" if position == index + 1 && ref.type == :at && size != 1
          shifted = ref.dup
          shifted.index = position + size - 1
          shifted.number = shifted.index
          Operand.new(shifted, tag: @tag, whole: @whole)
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
      end

      class Prefix
        getter last : Int32
        getter local : String
        getter initial : Operand?
        getter body : Text

        def initialize(@last : Int32, @local : String, @initial : Operand?, @body : Text)
        end

        def rewrite(index : Int32, size : Int32, replacement : Operand)
          Prefix.new(last > index ? last + size - 1 : last, local,
            initial.try(&.rewrite(index, size, replacement)),
            body.rewrite(&.rewrite(index, size, replacement)))
        end
      end

      class Program
        getter prefixes : Array(Prefix)
        getter body : Text
        getter initial : Operand?

        def initialize(@prefixes : Array(Prefix), @body : Text, @initial : Operand? = nil)
        end

        def expand(index : Int32, size : Int32, prefix : Prefix?, value : Operand, default_value : Bool = true)
          before, after = @prefixes.partition { |previous| previous.last <= index }
          rewritten = after.map(&.rewrite(index, size, value))
          body = @body.rewrite(&.rewrite(index, size, value))
          initial = @initial.try(&.rewrite(index, size, value))
          initial ||= value.whole_value if default_value && index == 0
          Program.new(before + (prefix ? [prefix] : [] of Prefix) + rewritten, body, initial)
        end

        def to_c : String
          String.build do |output|
            @prefixes.each do |prefix|
              output << " YYSTYPE #{prefix.local};"
              if initial = prefix.initial
                output << " #{prefix.local} = #{initial.to_c};"
              else
                output << " { static YYSTYPE yyzero; #{prefix.local} = yyzero; }"
              end
              output << " { " << prefix.body.to_c << " } "
            end
            output << " yyval = #{@initial.try(&.to_c)}; " if @initial
            output << @body.to_c
          end
        end

        def validate_tags!(rule_name : String, location : Lexer::Location)
          texts = @prefixes.map(&.body) + [@body]
          texts.each do |text|
            text.pieces.each do |piece|
              if piece.is_a?(Operand) && piece.local && !piece.whole? && !piece.tag
                raise location.generate_error_message("Tag is not specified for inline rule '#{rule_name}'")
              end
            end
          end
        end

        def render_crystal(& : Operand -> String) : String
          String.build do |output|
            @prefixes.each do |prefix|
              initial = prefix.initial
              output << "#{prefix.local} = #{initial ? yield(initial) : "nil"}\n"
              output << prefix.body.render { |operand| yield(operand) } << "\n"
            end
            output << "result = #{yield(@initial.as(Operand))}\n" if @initial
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
    end
  end
end
