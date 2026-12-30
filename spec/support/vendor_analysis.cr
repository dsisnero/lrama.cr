require "../../src/lrama"

module VendorAnalysis
  class Lexer
    include Lrama::Runtime::Lexer

    def initialize(@numbers : Array(Int32))
      @offset = 0
    end

    def next_token : Lrama::Runtime::Token
      number = @numbers[@offset]? || 0
      @offset += 1
      Lrama::Runtime::Token.new(number)
    end
  end

  class Parser < Lrama::Runtime::Parser
    def initialize(@tables : Lrama::Generator::Crystal::Tables)
      super()
    end

    {% for name in %w[yypact yypgoto yydefact yydefgoto yytable yycheck yyr1 yyr2] %}
      def {{ name.id }} : Array(Int32)
        @tables.{{ name.id }}
      end
    {% end %}
    {% for name in %w[yylast yyntokens yypact_ninf yytable_ninf yyfinal error_symbol eof_symbol] %}
      def {{ name.id }} : Int32
        @tables.{{ name.id }}
      end
    {% end %}

    def reduce(rule : Int32, values : Array(Lrama::Runtime::Value), locations : Array(Lrama::Runtime::Location?)) : Lrama::Runtime::Value
      nil
    end

    def error_recovery? : Bool
      false
    end

    def has_locations? : Bool
      false
    end
  end

  def self.accepts?(grammar : Lrama::Grammar, states : Lrama::States, sentence : Array(String))
    numbers = sentence.map { |name| grammar.find_symbol_by_s_value!(name).number || raise "Missing token number" }
    Parser.new(Lrama::TableBuilder.new(states, grammar).to_tables).parse(Lexer.new(numbers)) == 0
  end
end
