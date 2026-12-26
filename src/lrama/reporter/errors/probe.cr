require "../../runtime"
require "../../table_builder"

module Lrama
  class Reporter
    class Errors
      # An input ends at a lexer request, not at an implicit EOF. This exposes
      # exact parser configurations and charges EOF one read, just like a token.
      private class NeedToken < Exception
      end

      private class StepLimit < Exception
      end

      private class ProbeLexer
        include Lrama::Runtime::Lexer
        getter reads = 0

        def initialize(@symbols : Array(Int32))
        end

        def next_token : Lrama::Runtime::Token
          symbol = @symbols[@reads]? || raise NeedToken.new
          @reads += 1
          Lrama::Runtime::Token.new(symbol)
        end
      end

      private record Attempt,
        kind : Symbol,
        stack : Array(Int32),
        reads : Int32,
        unexpected : Int32,
        expected : Array(String)

      # Execute the production dispatch, packed defaults, gotos and LAC. Only
      # semantics, scanner profiles and recovery are disabled in the static model.
      private class Probe < Lrama::Runtime::Parser
        @steps = 0
        @unexpected = -1
        @expected = [] of String
        @on_error_rules : Array(Int32)
        @rule_lhs : Array(Int32)
        @rule_lengths : Array(Int32)

        def initialize(@table : Lrama::TableBuilder, @names : Hash(Int32, String), @lac : Bool, @max_steps : Int32)
          super()
          @on_error_rules = @table.on_error_reduce_rules
          @rule_lhs = @table.yyr1
          @rule_lengths = @table.yyr2
        end

        {% for name in %w[yypact yypgoto yydefact yydefgoto yytable yycheck] %}
          def {{ name.id }} : Array(Int32)
            @table.{{ name.id }}
          end
        {% end %}

        {% for name in %w[yylast yyntokens yypact_ninf yytable_ninf yyfinal error_symbol eof_symbol] %}
          def {{ name.id }} : Int32
            @table.{{ name.id }}
          end
        {% end %}

        def yyr1 : Array(Int32)
          @rule_lhs
        end

        def yyr2 : Array(Int32)
          @rule_lengths
        end

        def execute(symbols : Array(Int32)) : Attempt
          @steps = 0
          @unexpected = -1
          @expected.clear
          lexer = ProbeLexer.new(symbols)
          kind = begin
            parse(lexer) == 0 ? :accept : :error
          rescue NeedToken
            :need_token
          rescue StepLimit
            :step_limit
          end
          Attempt.new(kind, @state_stack.dup, lexer.reads, @unexpected, @expected.dup)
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
          @names[symbol]? || "token##{symbol}"
        end

        protected def on_error(token : Lrama::Runtime::Token, expected_tokens : Array(String)?)
          @unexpected = token.sym
          @expected = expected_tokens || [] of String
        end

        protected def runtime_before_reduce(length : Int32) : Nil
          tick
        end

        protected def runtime_before_lac_step : Nil
          tick
        end

        private def tick : Nil
          @steps += 1
          raise StepLimit.new if @steps > @max_steps
        end
      end
    end
  end
end
