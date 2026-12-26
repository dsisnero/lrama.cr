require "../lexer/location"
require "../lexer/grammar_file"
require "../parse_error"

module Lrama
  module Crg
    struct Token
      getter kind : Symbol
      getter text : String
      getter raw : String
      getter location : Lrama::Lexer::Location

      def initialize(@kind : Symbol, @text : String, @raw : String, @location : Lrama::Lexer::Location)
      end

      def eof? : Bool
        kind == :EOF
      end

      def punct?(value : String) : Bool
        kind == :PUNCT && text == value
      end

      def word?(value : String) : Bool
        kind == :IDENT && text == value
      end
    end

    struct FencedCode
      getter code : String
      getter location : Lrama::Lexer::Location

      def initialize(@code : String, @location : Lrama::Lexer::Location)
      end
    end

    struct DoBlock
      getter param : String
      getter code : String
      getter location : Lrama::Lexer::Location

      def initialize(@param : String, @code : String, @location : Lrama::Lexer::Location)
      end
    end

    class Lexer
      BLOCK_OPENERS = Set{
        "do", "if", "unless", "case", "begin", "while", "until",
        "for", "def", "class", "module", "struct", "lib", "macro",
        "union", "enum", "annotation", "select",
      }

      def initialize(@file : Lrama::Lexer::GrammarFile)
        @source = @file.text
        @chars = @source.chars
        @index = 0
        @line = 1
        @column = 0
      end

      def next_token : Token
        skip_trivia
        start_line = @line
        start_column = @column
        if eof?
          return Token.new(:EOF, "", "", location(start_line, start_column))
        end

        char = current_char
        if char == '"'
          scan_string(start_line, start_column)
        elsif char == '/'
          scan_regex(start_line, start_column)
        elsif ascii_letter?(char) || char == '_'
          scan_ident(start_line, start_column)
        elsif char.ascii_number?
          scan_integer(start_line, start_column)
        else
          scan_punct(start_line, start_column)
        end
      end

      def read_action_after_arrow : Action
        skip_reserved_whitespace
        if text_at?("<<<")
          fenced = read_fenced_after_opening
          Action.new(fenced.code, fenced.location, true)
        else
          if eof? || current_char == '|'
            error("expected action expression after =>")
          end
          start_index = @index
          start_line = @line
          start_column = @column
          while !eof? && current_char != '\n'
            consume_char
          end
          code = @chars[start_index...@index].join.rstrip
          error("empty action expression") if code.empty?
          Action.new(dedent_code(code), location(start_line, start_column), false)
        end
      end

      def read_fenced_code_after_keyword : FencedCode
        skip_reserved_whitespace
        unless text_at?("<<<")
          error("expected <<< fenced code block")
        end
        read_fenced_after_opening
      end

      # ameba:disable Metrics/CyclomaticComplexity
      def read_do_block : DoBlock
        skip_inline_whitespace
        param = "text"
        if !eof? && current_char == '|'
          consume_char
          start = @index
          while !eof? && current_char != '|' && current_char != '\n'
            consume_char
          end
          error("unterminated do block parameter list") if eof? || current_char != '|'
          param = @chars[start...@index].join.strip
          error("empty do block parameter") if param.empty?
          consume_char
        end
        body_start = @index
        body_line = @line
        body_column = @column
        depth = 1
        loop do
          error("unterminated do block") if eof?
          char = current_char
          if char == '#'
            consume_comment
          elsif char == '"'
            consume_quoted('"')
          elsif char == '\''
            consume_quoted('\'')
          elsif char == '<' && heredoc_delimiter_at(@index)
            consume_heredoc
          elsif ascii_letter?(char) || char == '_'
            word_start = @index
            word = consume_word
            next_index = @index
            while next_index < @chars.size && (@chars[next_index] == ' ' || @chars[next_index] == '\t' || @chars[next_index] == '\r' || @chars[next_index] == '\n')
              next_index += 1
            end
            method_call = next_index < @chars.size && @chars[next_index] == '('
            if BLOCK_OPENERS.includes?(word) && !method_call
              depth += 1
            elsif word == "end"
              depth -= 1
              if depth == 0
                code = @chars[body_start...word_start].join
                loc = Lrama::Lexer::Location.new(@file, body_line, body_column, @line, @column)
                return DoBlock.new(param, normalize_code(code), loc)
              end
            end
          else
            consume_char
          end
        end
      end

      private def scan_string(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        consume_char # opening quote
        decoded = String::Builder.new
        until eof?
          char = current_char
          if char == '"'
            consume_char
            raw = @chars[start_index...@index].join
            return Token.new(:STRING, decoded.to_s, raw, location(start_line, start_column))
          elsif char == '\\'
            consume_char
            error("unterminated string escape") if eof?
            escaped = consume_char
            decoded << decode_escape(escaped)
          elsif char == '\n'
            error("unterminated string literal")
          else
            decoded << consume_char
          end
        end
        error("unterminated string literal")
      end

      private def scan_regex(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        consume_char # opening slash
        pattern_start = @index
        escaped = false
        until eof?
          char = current_char
          if escaped
            escaped = false
            consume_char
          elsif char == '\\'
            escaped = true
            consume_char
          elsif char == '/'
            pattern = @chars[pattern_start...@index].join
            consume_char
            raw = @chars[start_index...@index].join
            return Token.new(:REGEX, pattern, raw, location(start_line, start_column))
          elsif char == '\n'
            error("unterminated regex literal")
          else
            consume_char
          end
        end
        error("unterminated regex literal")
      end

      private def scan_ident(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        while !eof? && (ascii_letter?(current_char) || current_char.ascii_number? || current_char == '_')
          consume_char
        end
        raw = @chars[start_index...@index].join
        Token.new(:IDENT, raw, raw, location(start_line, start_column))
      end

      private def scan_integer(start_line : Int32, start_column : Int32) : Token
        start_index = @index
        while !eof? && current_char.ascii_number?
          consume_char
        end
        raw = @chars[start_index...@index].join
        Token.new(:INTEGER, raw, raw, location(start_line, start_column))
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def scan_punct(start_line : Int32, start_column : Int32) : Token
        if text_at?("<<<") || text_at?(">>>") || text_at?("::") || text_at?("=>") ||
           text_at?("<=") || text_at?(">=")
          raw = @chars[@index...(@index + 3 <= @chars.size && (text_at?("<<<") || text_at?(">>>")) ? @index + 3 : @index + 2)].join
          3.times { consume_char } if raw.size == 3
          2.times { consume_char } if raw.size == 2
          return Token.new(:PUNCT, raw, raw, location(start_line, start_column))
        end
        char = current_char
        unless ",|(){}[]:@?*+;.=<>-!~".includes?(char)
          error("unexpected character #{char.inspect}")
        end
        consume_char
        raw = char.to_s
        Token.new(:PUNCT, raw, raw, location(start_line, start_column))
      end

      private def read_fenced_after_opening : FencedCode
        # current position is at <<<
        3.times { consume_char }
        skip_inline_whitespace
        if !eof? && current_char == '\n'
          consume_char
        end
        body_start = @index
        body_line = @line
        body_column = @column
        at_line_start = true
        while !eof?
          if at_line_start
            skip_inline_whitespace
            if text_at?(">>>")
              3.times { consume_char }
              code = @chars[body_start...(@index - 3)].join
              # Remove indentation before closing >>> that was consumed above.
              code = strip_closing_indent(code)
              loc = Lrama::Lexer::Location.new(@file, body_line, body_column, @line, @column)
              return FencedCode.new(normalize_code(code), loc)
            end
          end
          if current_char == '<' && heredoc_delimiter_at(@index)
            consume_heredoc
            at_line_start = true
            next
          end
          char = consume_char
          at_line_start = char == '\n'
        end
        error("unterminated <<< fenced block")
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def heredoc_delimiter_at(at : Int32) : Tuple(String, Bool, Int32)?
        return unless @chars[at]? == '<' && @chars[at + 1]? == '<'
        index = at + 2
        indented = false
        modifier = @chars[index]?
        if modifier == '-' || modifier == '~'
          indented = true
          index += 1
        end
        quote = @chars[index]?
        if quote != '\'' && quote != '"'
          quote = nil
        else
          index += 1
        end
        start = index
        while index < @chars.size
          char = @chars[index].as(Char)
          break unless ascii_letter?(char) || char.ascii_number? || char == '_'
          index += 1
        end
        return if index == start
        delimiter = @chars[start...index].join
        if quoted = quote
          return unless @chars[index]? == quoted
          index += 1
        elsif !indented && !(delimiter[0] >= 'A' && delimiter[0] <= 'Z')
          return
        end
        {delimiter, indented, index}
      end

      private def consume_heredoc : Bool
        info = heredoc_delimiter_at(@index)
        return false unless info
        delimiter, indented, _ = info
        while !eof? && current_char != '\n'
          consume_char
        end
        consume_char if !eof?
        loop do
          error("unterminated heredoc #{delimiter}") if eof?
          line_start = @index
          while !eof? && current_char != '\n'
            consume_char
          end
          line = @chars[line_start...@index].join
          consume_char if !eof? && current_char == '\n'
          return true if (indented ? line.strip : line) == delimiter
        end
      end

      private def strip_closing_indent(code : String) : String
        # The closing line's leading whitespace was not part of the body only if
        # it was consumed after the last newline; split it away.
        if index = code.rindex('\n')
          tail = code[(index + 1)..]
          return code[0..index] if tail.strip.empty?
        end
        code
      end

      private def skip_trivia
        loop do
          skip_inline_whitespace
          if !eof? && current_char == '\n'
            consume_char
          elsif !eof? && current_char == '#'
            consume_comment
          else
            break
          end
        end
      end

      private def skip_reserved_whitespace
        loop do
          skip_inline_whitespace
          if !eof? && current_char == '\n'
            consume_char
          elsif !eof? && current_char == '#'
            consume_comment
          else
            break
          end
        end
      end

      private def skip_inline_whitespace
        while !eof? && (current_char == ' ' || current_char == '\t' || current_char == '\r')
          consume_char
        end
      end

      private def consume_comment
        while !eof? && current_char != '\n'
          consume_char
        end
      end

      private def consume_quoted(quote : Char)
        consume_char
        until eof?
          char = consume_char
          if char == '\\'
            consume_char unless eof?
          elsif char == quote
            return
          elsif char == '\n'
            error("unterminated quoted literal")
          end
        end
        error("unterminated quoted literal")
      end

      private def consume_word : String
        start_index = @index
        while !eof? && (ascii_letter?(current_char) || current_char.ascii_number? || current_char == '_')
          consume_char
        end
        @chars[start_index...@index].join
      end

      private def decode_escape(char : Char) : Char
        case char
        when 'n' then '\n'
        when 't' then '\t'
        when 'r' then '\r'
        when 'f' then '\f'
        when 'v' then '\v'
        when '0' then '\0'
        else          char
        end
      end

      private def normalize_code(code : String) : String
        lines = code.split('\n')
        while lines.first?.try(&.strip) == ""
          lines.shift
        end
        while lines.last?.try(&.strip) == ""
          lines.pop
        end
        return "" if lines.empty?
        dedent_code(lines.join("\n"))
      end

      private def dedent_code(code : String) : String
        lines = code.split('\n')
        indents = lines.compact_map do |line|
          next if line.strip.empty?
          line.size - line.lstrip.size
        end
        return code if indents.empty?
        min_indent = indents.min
        return code if min_indent <= 0
        lines.map { |line| line.size >= min_indent ? line[min_indent..] : line.lstrip }.join("\n")
      end

      private def text_at?(text : String) : Bool
        chars = text.chars
        return false if @index + chars.size > @chars.size
        chars.each_with_index do |char, offset|
          return false unless @chars[@index + offset] == char
        end
        true
      end

      private def eof? : Bool
        @index >= @chars.size
      end

      private def current_char : Char
        @chars[@index]
      end

      private def consume_char : Char
        char = @chars[@index]
        @index += 1
        if char == '\n'
          @line += 1
          @column = 0
        else
          @column += 1
        end
        char
      end

      private def ascii_letter?(char : Char) : Bool
        (char >= 'a' && char <= 'z') || (char >= 'A' && char <= 'Z')
      end

      private def location(start_line : Int32, start_column : Int32) : Lrama::Lexer::Location
        Lrama::Lexer::Location.new(@file, start_line, start_column, @line, @column)
      end

      private def error(message : String)
        loc = location(@line, @column)
        raise ParseError.new(loc.generate_error_message(message))
      end
    end
  end
end
