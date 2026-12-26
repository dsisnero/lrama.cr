require "set"
require "string_scanner"

module Lrama
  # Lexical islands for native Crystal snippets. Offsets are character indices,
  # matching StringScanner/grammar references; the original bytes are never masked.
  module NativeCode
    class Error < Exception
      getter offset : Int32

      def initialize(message : String, @offset : Int32)
        super(message)
      end
    end

    record Token, kind : Symbol, text : String, start : Int32, finish : Int32, operand : Bool
    private record Heredoc, delimiter : String, interpolate : Bool, start : Int32
    REFERENCE_PATTERN = /
        # $ references
        \$(#{Lexer::TAG_PATTERN})?(?:
          (\$)                            # $$, $<long>$
        | (\d+)                           # $1, $2, $<long>1
        | ([a-zA-Z_][a-zA-Z0-9_]*)        # $foo, $expr, $<long>program
        | \[([a-zA-Z_.][-a-zA-Z0-9_.]*)\] # $[expr.right], $[expr-right]
        )
      |
        # @ references
        @(?:
          (\$)                            # @$
        | (\d+)                           # @1
        | ([a-zA-Z_][a-zA-Z0-9_]*)        # @foo, @expr
        | \[([a-zA-Z_.][-a-zA-Z0-9_.]*)\] # @[expr.right], @[expr-right]
        )
      |
        # $: references
        \$:
        (?:
          (\$)                            # $:$
        | (\d+)                           # $:1
        | ([a-zA-Z_][a-zA-Z0-9_]*)        # $:foo, $:expr
        | \[([a-zA-Z_.][-a-zA-Z0-9_.]*)\] # $:[expr.right], $:[expr-right]
        )
    /x

    class Scanner
      getter index : Int32
      getter active : Array(Bool)
      getter islands : Array(Bool)
      @pending = [] of Heredoc
      @expects_operand = true
      @after_dot = false
      @command_candidate = false

      OPERAND_KEYWORDS = Set{
        "return", "yield", "raise", "break", "next", "if", "unless", "while", "until", "when",
        "then", "else", "elsif", "do", "begin", "rescue", "ensure", "case", "in",
      }

      def initialize(@source : String, @index : Int32 = 0, *, locals : Array(String) = [] of String)
        @chars = @source.chars
        @active = Array(Bool).new(@chars.size, false)
        @islands = Array(Bool).new(@chars.size, false)
        @locals = locals.to_set
        @references = StringScanner.new(@source)
      end

      def scan : Array(Bool)
        while next_token
        end
        @active
      end

      # Consume one top-level unit. Interpolations are recursively marked as
      # executable, but remain inside the literal token for outer block capture.
      # ameba:disable Metrics/CyclomaticComplexity
      def next_token : Token?
        if @index >= @chars.size
          fail_at("unterminated heredoc", @pending.first.start) unless @pending.empty?
          return
        end
        start = @index
        operand = @expects_operand
        char = @chars[@index]
        kind = :code
        if char == '\\' && (@chars[@index + 1]? == '\n' || (@chars[@index + 1]? == '\r' && @chars[@index + 2]? == '\n'))
          @index += @chars[@index + 1]? == '\r' ? 3 : 2
          kind = :space
        elsif char == '\n'
          @index += 1
          @expects_operand = true
          read_heredocs
          kind = :newline
        elsif char.ascii_whitespace?
          @index += 1
          while @chars[@index]?.try { |value| value != '\n' && value.ascii_whitespace? }
            @index += 1
          end
          kind = :space
        elsif char == '#'
          until @index >= @chars.size || @chars[@index] == '\n'
            @index += 1
          end
          kind = :comment
        elsif char == '"' || char == '\'' || char == '`'
          @index += 1
          read_literal(char, char, char != '\'', start)
          @expects_operand = false
          kind = :literal
        elsif char == ':' && @expects_operand && @chars[@index + 1]?.try { |value| value.letter? || value == '_' }
          @index += 2
          while @chars[@index]?.try { |value| value.alphanumeric? || value == '_' || value == '?' || value == '!' }
            @index += 1
          end
          @expects_operand = false
          kind = :literal
        elsif starts?("/*")
          fail_at("C comments are not supported in native code; use #", start)
        elsif char == '%' && !@after_dot && read_percent
          @expects_operand = false
          kind = :literal
        elsif starts?("<<-") && read_heredoc_header
          @expects_operand = false
          kind = :literal
        elsif starts?("<<~") || starts?("<<'") || starts?("<<\"")
          fail_at("unsupported native heredoc; use <<-NAME or <<-'NAME'", start)
        elsif starts?("{{") || starts?("{%")
          fail_at("Crystal macro islands are not supported in native actions/converters", start)
        elsif char == '/' && @after_dot
          @index += 1
          @index += 1 if @chars[@index]? == '/'
          @expects_operand = false
        elsif char == '/' && @expects_operand
          fail_at("C comments are not supported in native code; use #", start) if starts?("/*")
          @index += 1
          read_literal('/', '/', true, start)
          read_regex_options
          @expects_operand = false
          kind = :literal
        elsif char == '/'
          read_division
        elsif (char == '$' || char == '@') && read_reference
          @expects_operand = false
          kind = :reference
        elsif char.letter? || char == '_'
          @index += 1
          while @chars[@index]?.try { |value| value.alphanumeric? || value == '_' }
            @index += 1
          end
          @index += 1 if @chars[@index]? == '?' || @chars[@index]? == '!'
          word = @chars[start...@index].join
          kind = if @after_dot
                   :method
                 elsif @chars[@index]? == ':' && @chars[@index + 1]? != ':'
                   :key
                 else
                   :word
                 end
          @expects_operand = kind == :key || (kind == :word && OPERAND_KEYWORDS.includes?(word))
        elsif char.ascii_number?
          @index += 1
          while @chars[@index]?.try { |value| value.alphanumeric? || value == '_' }
            @index += 1
          end
          @expects_operand = false
        else
          @index += 1
          @expects_operand = !")]}".includes?(char)
        end
        if kind == :literal || (kind == :newline && @index > start + 1)
          ((start + 1)...@index).each { |position| @islands[position] = true }
        end
        if kind == :code || kind == :word || kind == :method || kind == :reference
          (start...@index).each { |position| @active[position] = true }
        end
        unless kind == :space || kind == :comment || (kind == :newline && @after_dot)
          @after_dot = kind == :code && char == '.'
          @command_candidate = (kind == :word || kind == :method) && !@expects_operand && !@locals.includes?(@chars[start...@index].join)
        end
        Token.new(kind, @chars[start...@index].join, start, @index, operand)
      end

      private def read_reference : Bool
        @references.offset = @index
        return false unless @references.scan(REFERENCE_PATTERN)
        @index = @references.offset
        true
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def read_division : Nil
        # Command-argument slash syntax depends on local-variable/parser context.
        # Reject its ambiguous spelling instead of silently rewriting a regex.
        following = @chars[@index + 1]?
        previous = @chars[@index - 1]?
        if @command_candidate && previous.try(&.ascii_whitespace?) && following && !following.ascii_whitespace? && following != '/' && following != '='
          cursor = @index + 1
          while cursor < @chars.size && @chars[cursor] != '\n'
            if @chars[cursor] == '\\'
              cursor += 2
              next
            end
            if @chars[cursor] == '/'
              fail_at("ambiguous command-argument slash; use parentheses or %r(...) for a regex, or spaces around division", @index)
            end
            cursor += 1
          end
        end
        @index += 1
        @index += 1 if @chars[@index]? == '/' # Crystal floor division
        @index += 1 if @chars[@index]? == '='
        @expects_operand = true
      end

      # Crystal supports these delimiters/forms, not Ruby's arbitrary punctuation
      # delimiters or %s/%I/%R forms. Keep unsupported forms explicit.
      # ameba:disable Metrics/CyclomaticComplexity
      private def read_percent : Bool
        start = @index
        cursor = start + 1
        form = @chars[cursor]?
        return false unless form
        if form.ascii_letter?
          cursor += 1
          delimiter = @chars[cursor]?
          if !"qQrwWix".includes?(form) && delimiter && "([{<|".includes?(delimiter)
            fail_at("unsupported native percent literal %#{form}", start)
          end
          return false unless "qQrwWix".includes?(form)
        end
        opener = @chars[cursor]?
        unless opener && "([{<|".includes?(opener)
          if form.ascii_letter? && @expects_operand
            fail_at("native percent literals require (), [], {}, <> or | | delimiters", start)
          end
          return false
        end
        closer = case opener
                 when '(' then ')'
                 when '[' then ']'
                 when '{' then '}'
                 when '<' then '>'
                 else          '|'
                 end
        @index = cursor + 1
        read_literal(opener, closer, !{'q', 'w', 'i'}.includes?(form), start)
        read_regex_options if form == 'r'
        true
      end

      private def read_regex_options : Nil
        while char = @chars[@index]?
          break unless char.ascii_letter?
          fail_at("unsupported native regex option #{char}", @index) unless "imx".includes?(char)
          @index += 1
        end
      end

      private def read_literal(opener : Char, closer : Char, interpolate : Bool, start : Int32) : Nil
        depth = 1
        while char = @chars[@index]?
          if char == '\\'
            @index += 2
          elsif interpolate && starts?(%q(#{))
            @index += 2
            read_interpolation(start)
          elsif char == closer
            @index += 1
            depth -= 1
            return if depth == 0
          elsif opener != closer && char == opener
            depth += 1
            @index += 1
          else
            @index += 1
          end
        end
        fail_at("unterminated native literal", start)
      end

      private def read_interpolation(start : Int32) : Nil
        saved_operand, saved_dot, saved_pending = @expects_operand, @after_dot, @pending
        saved_command, saved_locals = @command_candidate, @locals
        @command_candidate = false
        @locals = @locals.dup
        @expects_operand = true
        @after_dot = false
        @pending = [] of Heredoc
        depth = 1
        while token = next_token
          next unless token.kind == :code
          if token.text == "{"
            depth += 1
          elsif token.text == "}"
            depth -= 1
            if depth == 0
              @active[token.start] = false
              @expects_operand, @after_dot, @pending = saved_operand, saved_dot, saved_pending
              @command_candidate, @locals = saved_command, saved_locals
              return
            end
          end
        end
        fail_at("unterminated native interpolation", start)
      end

      private def read_heredoc_header : Bool
        @references.offset = @index
        return false unless @references.scan(/<<-(?:'([A-Za-z_][A-Za-z0-9_]*)'|([A-Za-z_][A-Za-z0-9_]*))/)
        delimiter = @references[1]? || @references[2]? || raise "missing heredoc delimiter"
        @pending << Heredoc.new(delimiter, @references[1]?.nil?, @index)
        @index = @references.offset
        true
      end

      # ameba:disable Metrics/CyclomaticComplexity
      private def read_heredocs : Nil
        until @pending.empty?
          heredoc = @pending.shift
          cursor = @index
          body_end = -1
          finish = -1
          while cursor < @chars.size
            line_start = cursor
            while cursor < @chars.size && @chars[cursor] != '\n'
              cursor += 1
            end
            line = @chars[line_start...cursor].join
            cursor += 1 if @chars[cursor]? == '\n'
            if line.strip == heredoc.delimiter
              body_end, finish = line_start, cursor
              break
            end
          end
          fail_at("unterminated native heredoc #{heredoc.delimiter}", heredoc.start) if body_end < 0
          while @index < body_end
            if @chars[@index] == '\\' && heredoc.interpolate
              @index += 2
            elsif heredoc.interpolate && starts?(%q(#{))
              @index += 2
              read_interpolation(heredoc.start)
              fail_at("heredoc terminator inside interpolation is unsupported", body_end) if @index > body_end
            else
              @index += 1
            end
          end
          @index = finish
        end
      end

      private def starts?(text : String) : Bool
        text.chars.each_with_index.all? { |char, offset| @chars[@index + offset]? == char }
      end

      private def fail_at(message : String, offset : Int32) : NoReturn
        raise Error.new(message, offset)
      end
    end

    # Indentation belongs to executable source, never to literal payload lines.
    # Heredoc body/terminator indentation stays together, preserving dedentation.
    def self.indent(code : String, prefix : String, *, rstrip : Bool = true, locals : Array(String) = [] of String) : String
      scanner = Scanner.new(code, locals: locals)
      scanner.scan
      offset = 0
      code.split('\n').map do |line|
        inside = scanner.islands[offset]? || false
        literal_newline = scanner.islands[offset + line.size]? || false
        offset += line.size + 1
        if inside
          line
        else
          content = rstrip && !literal_newline ? line.rstrip : line
          content.strip.empty? ? "" : prefix + content
        end
      end.join("\n")
    end

    def self.dedent(code : String, *, locals : Array(String) = [] of String) : String
      scanner = Scanner.new(code, locals: locals)
      scanner.scan
      offset = 0
      lines = code.split('\n')
      protected_lines = lines.map do |line|
        inside = scanner.islands[offset]? || false
        offset += line.size + 1
        inside
      end
      indents = lines.each_with_index.compact_map do |line, index|
        next if protected_lines[index] || line.strip.empty?
        line.size - line.lstrip.size
      end
      margin = indents.min? || 0
      lines.each_with_index.map do |line, index|
        if protected_lines[index]
          line
        elsif line.size >= margin
          line[margin..]
        else
          line.lstrip
        end
      end.join("\n")
    end
  end
end
