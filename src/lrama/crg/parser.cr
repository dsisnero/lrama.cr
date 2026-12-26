require "../parse_error"
require "./ast"
require "./lexer"

module Lrama
  module Crg
    class Parser
      @peeked : Token?

      def initialize(@file : Lrama::Lexer::GrammarFile)
        @lexer = Lexer.new(@file)
        @current = @lexer.next_token
        @peeked = nil
      end

      # ameba:disable Metrics/CyclomaticComplexity
      def parse : GrammarDecl
        expect_word("grammar")
        name = expect_ident
        grammar = GrammarDecl.new(name.text)
        inline = false
        public_rule = false
        precedence_override : String? = nil

        loop do
          if @current.eof?
            error("expected `end` to close grammar")
          elsif @current.word?("end")
            consume
            break
          elsif @current.punct?("@")
            inline, public_rule, precedence_override = parse_annotations
          elsif @current.word?("require")
            consume
            token = @current
            error("expected string after require") unless token.kind == :STRING
            advance
            grammar.requires << {token.text, token.location}
          elsif @current.word?("prologue") || @current.word?("epilogue")
            kind = @current.text
            code = @lexer.read_fenced_code_after_keyword
            advance_raw
            block = CodeBlock.new(code.code, code.location)
            if kind == "prologue"
              grammar.prologue = block
            else
              grammar.epilogue = block
            end
          elsif @current.word?("start")
            consume
            grammar.start_symbol = expect_ident.text
          elsif @current.word?("locations")
            consume
            grammar.locations = true
          elsif @current.word?("lr")
            consume
            expect_punct(":")
            lr_token = expect_ident
            grammar.lr_type = lr_token.text
          elsif @current.word?("expect")
            consume
            number = @current
            error("expected integer after expect") unless number.kind == :INTEGER
            advance
            grammar.expect = number.text.to_i32
          elsif @current.word?("tokens")
            consume
            expect_word("do")
            parse_tokens_block(grammar)
          elsif @current.word?("precedence")
            consume
            expect_word("do")
            parse_precedence_block(grammar)
          elsif @current.word?("params")
            consume
            expect_word("do")
            parse_params_block(grammar)
          elsif @current.word?("hooks")
            consume
            expect_word("do")
            parse_hooks_block(grammar)
          elsif @current.word?("on_error_reduce")
            loc = @current.location
            consume
            names = parse_ident_list.map(&.text)
            grammar.on_error_reduces << OnErrorReduceDecl.new(names, loc)
          elsif @current.word?("initial")
            consume
            if @current.word?("do")
              block = @lexer.read_do_block
              advance_raw
              grammar.initial_action = Action.new(block.code, block.location, true)
            else
              error("expected `do` after initial")
            end
          elsif @current.word?("rule")
            rule = parse_rule(inline, public_rule, precedence_override)
            inline = false
            public_rule = false
            precedence_override = nil
            grammar.rules << rule
          else
            error("unexpected token in grammar: #{@current.text.inspect}")
          end
        end

        error("unexpected token after grammar end: #{@current.text.inspect}") unless @current.eof?
        grammar
      end

      private def parse_annotations : Tuple(Bool, Bool, String?)
        inline = false
        public_rule = false
        precedence : String? = nil
        while @current.punct?("@")
          consume
          expect_punct("[")
          name = expect_ident.text
          case name
          when "inline"
            inline = true
          when "public"
            public_rule = true
          when "precedence"
            expect_punct("(")
            expect_punct(":") if @current.punct?(":")
            precedence = expect_ident.text
            expect_punct(")")
          else
            error("unknown annotation: #{name}")
          end
          expect_punct("]")
        end
        {inline, public_rule, precedence}
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def parse_tokens_block(grammar : GrammarDecl)
        loop do
          error("unexpected end of file in tokens block") if @current.eof?
          break if @current.word?("end")
          loc = @current.location
          if @current.word?("skip") || @current.word?("layout")
            layout = @current.word?("layout")
            consume
            pattern = parse_pattern
            states = parse_rule_states
            grammar.tokens << SkipDecl.new(pattern, layout, loc, states)
          elsif @current.word?("token")
            consume
            name = expect_ident
            type_name : String? = nil
            if @current.punct?(":")
              consume
              type_name = parse_type
            end
            expect_punct("=")
            pattern = parse_pattern
            states = parse_rule_states
            converter : Converter? = nil
            if @current.word?("do")
              block = @lexer.read_do_block
              advance_raw
              converter = Converter.new(block.param, block.code, block.location)
            end
            grammar.tokens << TokenDecl.new(name.text, type_name, pattern, converter, name.location, states)
          elsif @current.word?("keywords")
            consume
            case_insensitive = false
            if @current.word?("case_insensitive")
              case_insensitive = true
              consume
            end
            expect_punct(":") if @current.punct?(":")
            names = parse_ident_list
            grammar.tokens << KeywordDecl.new(names.map(&.text), case_insensitive, loc)
          elsif @current.word?("keyword")
            consume
            names = parse_ident_list
            grammar.tokens << KeywordDecl.new(names.map(&.text), false, loc)
          elsif @current.word?("state")
            consume
            name = expect_ident
            grammar.tokens << StateDecl.new(name.text, name.location)
          elsif @current.word?("fragment")
            consume
            name = expect_ident
            expect_punct("=")
            pattern = parse_pattern
            grammar.tokens << FragmentDecl.new(name.text, pattern, name.location)
          elsif @current.word?("error_token")
            consume
            name = expect_ident
            error("expected => after error_token name") unless @current.punct?("=>")
            action = @lexer.read_action_after_arrow
            advance_raw
            grammar.tokens << ErrorTokenDecl.new(name.text, action, loc)
          elsif @current.word?("symbol_set")
            consume
            name = expect_ident
            expect_punct("=")
            names = parse_ident_list
            grammar.symbol_sets << SymbolSetDecl.new(name.text, names.map(&.text), name.location)
          elsif @current.word?("lex_prec")
            consume
            left = expect_ident
            operator = parse_lexical_operator
            right = expect_ident
            grammar.lex_precs << LexPrecDecl.new(left.text, operator, right.text, loc)
          elsif @current.word?("lex_tie")
            consume
            left, right = parse_lexical_pair("lex_tie")
            grammar.lex_ties << LexTieDecl.new(left, right, loc)
          elsif @current.word?("lex_no_tie")
            consume
            left, right = parse_lexical_pair("lex_no_tie")
            grammar.lex_no_ties << LexNoTieDecl.new(left, right, loc)
          else
            error("unexpected token in tokens block: #{@current.text.inspect}")
          end
        end
        consume # end
      end

      private def parse_lexical_operator : String
        first = @current
        unless first.punct?("<") || first.punct?("-")
          error("expected lexical precedence operator, got #{first.text.inspect}")
        end
        consume
        second = @current
        if first.text == "<"
          if second.punct?("~")
            consume
            "<~"
          elsif second.punct?("-")
            consume
            "<-"
          elsif second.punct?("<")
            consume
            "<<"
          elsif second.word?("s")
            consume
            "<s"
          else
            error("unknown lexical precedence operator `<#{second.text}`")
          end
        else
          if second.punct?("~")
            consume
            "-~"
          elsif second.punct?("<")
            consume
            "-<"
          elsif second.word?("s")
            consume
            "-s"
          else
            error("unknown lexical precedence operator `-#{second.text}`")
          end
        end
      end

      private def parse_lexical_pair(label : String) : Tuple(String, String)
        left = expect_ident
        error("expected comma in #{label}") unless @current.punct?(",")
        consume
        right = expect_ident
        {left.text, right.text}
      end

      private def parse_rule_states : Array(String)
        states = ["INITIAL"]
        if @current.word?("in")
          consume
          expect_punct(":")
          states = [] of String
          states << expect_ident.text
          while @current.punct?(",")
            consume
            states << expect_ident.text
          end
        end
        states
      end

      private def parse_ident_list : Array(Token)
        names = [] of Token
        names << expect_ident
        while @current.punct?(",")
          consume
          names << expect_ident
        end
        names
      end

      private def parse_pattern : Pattern
        token = @current
        case token.kind
        when :REGEX
          advance
          Pattern.new(:regex, token.text, token.raw, token.location)
        when :STRING
          advance
          Pattern.new(:literal, token.text, token.raw, token.location)
        else
          error("expected regex or string pattern")
        end
      end

      private def parse_precedence_block(grammar : GrammarDecl)
        loop do
          error("unexpected end of file in precedence block") if @current.eof?
          break if @current.word?("end")
          loc = @current.location
          kind_token = expect_ident
          kind = case kind_token.text
                 when "left"       then :left
                 when "right"      then :right
                 when "nonassoc"   then :nonassoc
                 when "precedence" then :precedence
                 else                   error("unknown precedence kind: #{kind_token.text}")
                 end
          if kind == :precedence && @current.punct?(":")
            consume
            name = expect_ident.text
            grammar.precedences << PrecedenceGroup.new(:named, [] of PrecedenceItem, name, loc)
            next
          end
          items = [] of PrecedenceItem
          loop do
            token = @current
            if token.kind == :STRING
              advance
              items << PrecedenceItem.new(true, token.text, token.raw, token.location)
            elsif token.kind == :IDENT
              advance
              items << PrecedenceItem.new(false, token.text, token.raw, token.location)
            else
              error("expected precedence token")
            end
            if @current.punct?(",")
              consume
              next
            end
            break
          end
          grammar.precedences << PrecedenceGroup.new(kind, items, nil, loc)
        end
        consume # end
      end

      private def parse_params_block(grammar : GrammarDecl)
        loop do
          error("unexpected end of file in params block") if @current.eof?
          break if @current.word?("end")
          loc = @current.location
          kind_token = expect_ident
          kind = case kind_token.text
                 when "common" then :common
                 when "parse"  then :parse
                 when "lex"    then :lex
                 else               error("unknown param kind: #{kind_token.text}")
                 end
          name = expect_ident
          expect_punct(":")
          type_name = parse_type
          grammar.params << ParamDecl.new(kind, name.text, type_name, loc)
          consume if @current.punct?(",")
        end
        consume # end
      end

      private def parse_hooks_block(grammar : GrammarDecl)
        loop do
          error("unexpected end of file in hooks block") if @current.eof?
          break if @current.word?("end")
          loc = @current.location
          hook_token = expect_ident
          kind = case hook_token.text
                 when "after_shift"             then :after_shift
                 when "before_reduce"           then :before_reduce
                 when "after_reduce"            then :after_reduce
                 when "after_shift_error_token" then :after_shift_error_token
                 when "after_pop_stack"         then :after_pop_stack
                 else                                error("unknown hook: #{hook_token.text}")
                 end
          expect_punct(":") if @current.punct?(":")
          function = expect_ident
          grammar.hooks << HookDecl.new(kind, function.text, loc)
          consume if @current.punct?(",")
        end
        consume # end
      end

      private def parse_rule(inline : Bool, public_rule : Bool, precedence_override : String?) : RuleDecl
        loc = @current.location
        expect_word("rule")
        name = expect_ident
        type_parameters = [] of String
        if @current.punct?("<")
          consume
          type_parameters << expect_ident.text
          while @current.punct?(",")
            consume
            type_parameters << expect_ident.text
          end
          expect_punct(">")
        end
        parameters = [] of String
        parameter_types = {} of String => String
        if @current.punct?("(")
          consume
          loop do
            parameter = expect_ident
            parameters << parameter.text
            if @current.punct?(":")
              consume
              parameter_types[parameter.text] = parse_type
            end
            if @current.punct?(",")
              consume
              next
            end
            break
          end
          expect_punct(")")
        end
        expect_punct(":")
        return_type = parse_type
        alternatives = [] of Alternative
        loop do
          if @current.punct?("|")
            consume
          end
          alt_loc = @current.location
          alt_precedence = parse_alternative_precedence
          elements = parse_elements_until_alternative_end
          action : Action? = nil
          if @current.punct?("=>")
            action = @lexer.read_action_after_arrow(elements.select(BoundElement).map(&.name))
            advance_raw
          end
          alternatives << Alternative.new(elements, action, alt_loc, alt_precedence)
          if @current.punct?("|")
            next
          elsif @current.word?("end")
            consume
            break
          elsif @current.eof?
            error("expected `end` to close rule #{name.text}")
          else
            error("expected `|` or `end` in rule #{name.text}")
          end
        end
        RuleDecl.new(name.text, type_parameters, parameters, parameter_types, return_type, alternatives, inline, public_rule, precedence_override, loc)
      end

      private def parse_alternative_precedence : String?
        precedence : String? = nil
        while @current.punct?("@")
          consume
          expect_punct("[")
          name = expect_ident.text
          unless name == "precedence"
            error("unknown alternative annotation: #{name}")
          end
          expect_punct("(")
          expect_punct(":") if @current.punct?(":")
          precedence = expect_ident.text
          expect_punct(")")
          expect_punct("]")
        end
        precedence
      end

      private def parse_elements_until_alternative_end : Array(Element)
        elements = [] of Element
        loop do
          if @current.punct?("|") || @current.punct?("=>") || @current.word?("end") || @current.eof?
            break
          end
          if @current.punct?(",")
            consume
            next
          end
          elements << parse_element
        end
        elements
      end

      private def parse_element : Element
        start_loc = @current.location
        base : Element = if @current.kind == :IDENT
          next_token = peek
          if next_token.punct?(":")
            name = consume.text
            consume # colon
            inner = parse_element
            BoundElement.new(name, inner, start_loc)
          else
            parse_base_element
          end
        else
          parse_base_element
        end
        while @current.punct?("?") || @current.punct?("*") || @current.punct?("+")
          op_token = consume
          base = QuantifiedElement.new(base, op_token.text[0], start_loc)
        end
        base
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def parse_base_element : Element
        token = @current
        if token.punct?("(")
          loc = token.location
          consume
          elements = [] of Element
          while !@current.punct?(")") && !@current.eof?
            if @current.punct?(",")
              consume
              next
            end
            elements << parse_element
          end
          error("unterminated group") unless @current.punct?(")")
          consume
          GroupElement.new(elements, loc)
        elsif token.kind == :STRING
          advance
          LiteralRef.new(token.text, token.raw, token.location)
        elsif token.kind == :IDENT
          advance
          if @current.punct?("(")
            consume
            args = [] of Element
            while !@current.punct?(")") && !@current.eof?
              if @current.punct?(",")
                consume
                next
              end
              args << parse_element
            end
            error("unterminated rule call") unless @current.punct?(")")
            consume
            CallElement.new(token.text, args, token.location)
          else
            SymbolRef.new(token.text, token.location)
          end
        else
          error("expected grammar element")
        end
      end

      private def parse_type : String
        result, _last_line = parse_type_union
        result
      end

      private def parse_type_union : Tuple(String, Int32)
        value, last_line = parse_type_primary
        loop do
          token = @current
          if token.punct?("|") && token.location.first_line == last_line
            consume
            right, right_line = parse_type_primary
            value = "#{value} | #{right}"
            last_line = right_line
          else
            break
          end
        end
        {value, last_line}
      end

      private def parse_type_primary : Tuple(String, Int32)
        token = expect_ident
        value = token.text.dup
        last_line = token.location.last_line
        while @current.punct?("::") && @current.location.first_line == last_line
          consume
          name = expect_ident
          value = "#{value}::#{name.text}"
          last_line = name.location.last_line
        end
        if @current.punct?("(") && @current.location.first_line == last_line
          consume
          args = [] of String
          while !@current.punct?(")") && !@current.eof?
            arg, _arg_line = parse_type_argument
            args << arg
            if @current.punct?(",")
              consume
            else
              break
            end
          end
          error("unterminated generic type") unless @current.punct?(")")
          closing = consume
          last_line = closing.location.last_line
          value = "#{value}(#{args.join(", ")})"
        end
        while @current.punct?("?") && @current.location.first_line == last_line
          closing = consume
          last_line = closing.location.last_line
          value = "#{value}?"
        end
        {value, last_line}
      end

      private def parse_type_argument : Tuple(String, Int32)
        if @current.kind == :INTEGER
          token = consume
          return {token.text, token.location.last_line}
        end
        parse_type_union
      end

      private def advance : Token
        previous = @current
        @current = @peeked || @lexer.next_token
        @peeked = nil
        previous
      end

      private def advance_raw : Token
        @current = @lexer.next_token
        @peeked = nil
        @current
      end

      private def consume : Token
        token = @current
        advance
        token
      end

      private def peek : Token
        @peeked ||= @lexer.next_token
      end

      private def expect_punct(value : String) : Token
        error("expected #{value.inspect}") unless @current.punct?(value)
        consume
      end

      private def expect_word(value : String) : Token
        error("expected #{value.inspect}") unless @current.word?(value)
        consume
      end

      private def expect_ident : Token
        error("expected identifier") unless @current.kind == :IDENT
        consume
      end

      private def error(message : String)
        raise ParseError.new(@current.location.generate_error_message(message))
      end
    end
  end
end
