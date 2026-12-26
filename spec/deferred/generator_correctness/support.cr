# ameba:disable Lint/SpecFilename
# Shared runtime oracle for promoted C3 and the remaining opt-in contracts.
require "../../spec_helper"

# C3 is in the normal suite; C4/C5 remain opt-in until repaired.
# A failing target remains a blocker; a passing seed is not full phase acceptance.
module DeferredGeneratorCorrectness
  def self.lower_y(source : String) : Lrama::Grammar
    grammar = Lrama::GrammarParser.new(Lrama::Lexer.new(Lrama::Lexer::GrammarFile.new("deferred.y", source))).parse
    grammar.prepare
    grammar.validate!
    grammar
  end

  def self.lower_crg(source : String) : Lrama::Grammar
    file = Lrama::Lexer::GrammarFile.new("deferred.crg", source)
    grammar = Lrama::Crg::Lowerer.new(Lrama::Crg::Parser.new(file).parse, file, {} of String? => String?, false).lower
    grammar.prepare
    grammar.validate!
    grammar
  end

  class SymbolsLexer
    include Lrama::Runtime::Lexer
    getter reads : Int32 = 0

    def initialize(@symbols : Array(Int32), @eof : Int32)
    end

    def next_token : Lrama::Runtime::Token
      symbol = @symbols[@reads]? || @eof
      @reads += 1
      Lrama::Runtime::Token.new(symbol)
    end
  end

  record Replay, status : Int32, error_state : Int32?, reads : Int32, unexpected : Int32?, expected : Array(String)

  # Use the real runtime, not the reporter's reachability algorithm as its oracle.
  class ReplayParser < Lrama::Runtime::Parser
    getter error_state : Int32? = nil
    @unexpected : Int32? = nil
    @expected = [] of String
    @names : Hash(Int32, String)
    @on_error_rules : Array(Int32)
    {% for name in %w[yypact yypgoto yydefact yydefgoto yytable yycheck yyr1 yyr2] %}
      def {{ name.id }} : Array(Int32)
        @table.{{ name.id }}
      end
    {% end %}

    {% for name in %w[yylast yyntokens yypact_ninf yytable_ninf yyfinal error_symbol eof_symbol] %}
      def {{ name.id }} : Int32
        @table.{{ name.id }}
      end
    {% end %}

    def initialize(@table : Lrama::TableBuilder, @lac : Bool = false, @names = {} of Int32 => String)
      super()
      @on_error_rules = @table.on_error_reduce_rules
    end

    def execute(symbols : Array(Int32)) : Replay
      @error_state = nil
      @unexpected = nil
      @expected.clear
      lexer = SymbolsLexer.new(symbols, eof_symbol)
      status = parse(lexer)
      Replay.new(status, @error_state, lexer.reads, @unexpected, @expected.dup)
    end

    def error_recovery? : Bool
      false
    end

    def has_locations? : Bool
      false
    end

    def reduce(rule : Int32, values : Array(Lrama::Runtime::Value), locations : Array(Lrama::Runtime::Location?)) : Lrama::Runtime::Value
      nil
    end

    protected def lookahead_correction? : Bool
      @lac
    end

    protected def on_error_reduce_rule(state : Int32) : Int32
      @on_error_rules[state]
    end

    protected def token_name(symbol : Int32) : String
      @names[symbol]? || super
    end

    protected def on_error(token : Lrama::Runtime::Token, expected_tokens : Array(String)?)
      @error_state = @state_stack.last?
      @unexpected = token.sym
      @expected = expected_tokens || [] of String
      super
    end
  end

  def self.symbol_numbers(grammar : Lrama::Grammar) : Hash(String, Int32)
    numbers = {} of String => Int32
    grammar.symbols.each do |symbol|
      next unless symbol.term?
      number = symbol.number || raise "Missing terminal number"
      name = symbol.display_name
      name = name[1...-1] if name.starts_with?('"') && name.ends_with?('"')
      numbers[name] = number
    end
    numbers
  end
end
