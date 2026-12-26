


require "../src/lrama/runtime"





module MinilangParserSemanticTypes
  alias Value = Lrama::Runtime::Value | Array(Int32)
  alias Token = Lrama::Runtime::TypedToken(Value)
  alias Lexer = Lrama::Runtime::TypedLexer(Value)
end

class MinilangParser < Lrama::Runtime::TypedParser(::MinilangParserSemanticTypes::Value)

  getter bindings : Hash(String, Int32)


  YYSYMBOL_YYEOF = 0

  YYSYMBOL_YYerror = 1

  YYSYMBOL_YYUNDEF = 2

  YYSYMBOL_let = 3

  YYSYMBOL_print = 4

  YYSYMBOL_NUM = 5

  YYSYMBOL_IDENT = 6

  YYSYMBOL_PLUS = 7

  YYSYMBOL_MINUS = 8

  YYSYMBOL_STAR = 9

  YYSYMBOL_SLASH = 10

  YYSYMBOL_LPAREN = 11

  YYSYMBOL_RPAREN = 12

  YYSYMBOL_EQUALS = 13

  YYSYMBOL_SEMI = 14

  YYSYMBOL_YYACCEPT = 15

  YYSYMBOL_crg_sep_nonempty = 16

  YYSYMBOL_crg_sep_list = 17

  YYSYMBOL_program = 18

  YYSYMBOL_stmt = 19

  YYSYMBOL_expr = 20

  YYEMPTY = -2
  YYERROR = 1
  YYEOF = 0
  YYUNDEF = 2
  YYNTOKENS = 15

  YYPACT = [
    -2, -3, 5, -9, -11, 14, -11, 2, -11, -11, 5, 16,
    -2, -11, 5, 10, 5, 5, 5, 5, -11, 16, -11, 3,
    3, -11, -11
  ]
  YYPGOTO = [-11, -11, -11, -11, 9, -10]
  YYDEFACT = [
    4, 0, 0, 5, 6, 0, 2, 0, 9, 10, 0, 8,
    0, 1, 0, 0, 0, 0, 0, 0, 3, 7, 15, 11,
    12, 13, 14
  ]
  YYDEFGOTO = [0, 3, 4, 5, 6, 11]
  YYTABLE = [
    15, 1, 2, 7, 21, 12, 23, 24, 25, 26, 8, 9,
    18, 19, 13, 14, 10, 16, 17, 18, 19, 20, 22, 16,
    17, 18, 19
  ]
  YYCHECK = [
    10, 3, 4, 6, 14, 14, 16, 17, 18, 19, 5, 6,
    9, 10, 0, 13, 11, 7, 8, 9, 10, 12, 12, 7,
    8, 9, 10
  ]
  YYR1 = [
    0, 15, 16, 16, 17, 17, 18, 19, 19, 20, 20, 20,
    20, 20, 20, 20
  ]
  YYR2 = [
    0, 2, 1, 3, 0, 1, 1, 4, 2, 1, 1, 3,
    3, 3, 3, 3
  ]
  YYLAST = 26
  YYPACT_NINF = -11
  YYTABLE_NINF = -1
  YYFINAL = 13
  STATE_TOKEN_PROFILES = [
    [3, 4],
    [6],
    [5, 6, 11],
    [14],
    [] of Int32,
    [0],
    [] of Int32,
    [13],
    [] of Int32,
    [] of Int32,
    [5, 6, 11],
    [7, 8, 9, 10],
    [3, 4],
    [] of Int32,
    [5, 6, 11],
    [7, 8, 9, 10, 12],
    [5, 6, 11],
    [5, 6, 11],
    [5, 6, 11],
    [5, 6, 11],
    [] of Int32,
    [7, 8, 9, 10],
    [] of Int32,
    [9, 10],
    [9, 10],
    [] of Int32,
    [] of Int32
  ]
  ON_ERROR_REDUCE_RULES = [
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0
  ]
  ERROR_RECOVERY = false
  HAS_LOCATIONS = true
  LAC_ENABLED = false

  def yypact : Array(Int32)
    YYPACT
  end

  def yypgoto : Array(Int32)
    YYPGOTO
  end

  def yydefact : Array(Int32)
    YYDEFACT
  end

  def yydefgoto : Array(Int32)
    YYDEFGOTO
  end

  def yytable : Array(Int32)
    YYTABLE
  end

  def yycheck : Array(Int32)
    YYCHECK
  end

  def yyr1 : Array(Int32)
    YYR1
  end

  def yyr2 : Array(Int32)
    YYR2
  end

  def yylast : Int32
    YYLAST
  end

  def yyntokens : Int32
    YYNTOKENS
  end

  def yypact_ninf : Int32
    YYPACT_NINF
  end

  def yytable_ninf : Int32
    YYTABLE_NINF
  end

  def yyfinal : Int32
    YYFINAL
  end

  def state_token_profile(state : Int32) : Lrama::Runtime::TokenProfile
    if state < 0 || state >= STATE_TOKEN_PROFILES.size
      raise "Unknown parser state: #{state}"
    end
    Lrama::Runtime::TokenProfile.new(STATE_TOKEN_PROFILES[state], state)
  end

  protected def state_profile_for(state : Int32) : Lrama::Runtime::TokenProfile?

    nil

  end

  protected def lookahead_correction? : Bool
    LAC_ENABLED
  end

  protected def on_error_reduce_rule(state : Int32) : Int32
    return 0 if state < 0 || state >= ON_ERROR_REDUCE_RULES.size
    ON_ERROR_REDUCE_RULES[state]
  end

  def error_symbol : Int32
    YYERROR
  end

  def eof_symbol : Int32
    YYEOF
  end

  def error_recovery? : Bool
    ERROR_RECOVERY
  end

  def has_locations? : Bool
    HAS_LOCATIONS
  end




  def result : Int32?
    super.as?(Int32)
  end


    protected def token_name(sym : Int32) : String
    case sym

    when 0
      "end of file"

    when 1
      "error"

    when 2
      "invalid token"

    when 3
      "let"

    when 4
      "print"

    when 5
      "NUM"

    when 6
      "IDENT"

    when 7
      "PLUS"

    when 8
      "MINUS"

    when 9
      "STAR"

    when 10
      "SLASH"

    when 11
      "LPAREN"

    when 12
      "RPAREN"

    when 13
      "EQUALS"

    when 14
      "SEMI"

    when 15
      "$accept"

    when 16
      "crg_sep_nonempty"

    when 17
      "crg_sep_list"

    when 18
      "program"

    when 19
      "stmt"

    when 20
      "expr"

    else
      "token##{sym}"
    end
  end


  CST_ENABLED = false



  def initialize(@bindings : Hash(String, Int32), @debug : Bool = false)
    super(@debug)
  end




  protected def build_repair_token(sym : Int32) : ::MinilangParserSemanticTypes::Token
    case sym

    when YYSYMBOL_let
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_print
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_NUM
      value = nil
      location = nil
       value = 0;
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_IDENT
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_PLUS
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_MINUS
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_STAR
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_SLASH
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_LPAREN
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_RPAREN
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_EQUALS
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_SEMI
      value = nil
      location = nil
       value = "";
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_program
      value = nil
      location = nil
       value = 0;
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_stmt
      value = nil
      location = nil
       value = 0;
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_expr
      value = nil
      location = nil
       value = 0;
      return ::MinilangParserSemanticTypes::Token.new(sym, value, location)


    else
      ::MinilangParserSemanticTypes::Token.new(sym)
    end
  end




  def reduce(rule : Int32, values : Array(::MinilangParserSemanticTypes::Value), locations : Array(Lrama::Runtime::Location?)) : ::MinilangParserSemanticTypes::Value
    stack_base = values.size - yyr2[rule]
    case rule
    when 0
      nil

    when 1
      # $accept -> program YYEOF (line 38)
      result = value_stack[stack_base + 0]?
      result


    when 2
      # crg_sep_nonempty -> stmt (line 39)
      result = value_stack[stack_base + 0]?
      result = begin
        __item = value_stack[stack_base + 0].as(Int32)
        [__item]
      end
      result


    when 3
      # crg_sep_nonempty -> crg_sep_nonempty SEMI stmt (line 39)
      result = value_stack[stack_base + 0]?
      result = begin
        __list = value_stack[stack_base + 0].as(Array(Int32))
        __item = value_stack[stack_base + 2].as(Int32)
        __list << __item
      end
      result


    when 4
      # crg_sep_list -> ε (line 39)
      result = nil
      result = begin
        Array(Int32).new
      end
      result


    when 5
      # crg_sep_list -> crg_sep_nonempty (line 39)
      result = value_stack[stack_base + 0]?
      result = begin
        __list = value_stack[stack_base + 0].as(Array(Int32))
        __list
      end
      result


    when 6
      # program -> crg_sep_list (line 39)
      result = value_stack[stack_base + 0]?
      result = begin
        stmts = value_stack[stack_base + 0].as(Array(Int32))
        stmts.last? || 0
      end
      result


    when 7
      # stmt -> let IDENT EQUALS expr (line 43)
      result = value_stack[stack_base + 0]?
      result = begin
        name = value_stack[stack_base + 1].as(String)
        e = value_stack[stack_base + 3].as(Int32)
        bindings[name] = e
        e
      end
      result


    when 8
      # stmt -> print expr (line 47)
      result = value_stack[stack_base + 0]?
      result = begin
        e = value_stack[stack_base + 1].as(Int32)
        puts e
        e
      end
      result


    when 9
      # expr -> NUM (line 54)
      result = value_stack[stack_base + 0]?
      result = begin
        n = value_stack[stack_base + 0].as(Int32)
        n
      end
      result


    when 10
      # expr -> IDENT (line 55)
      result = value_stack[stack_base + 0]?
      result = begin
        name = value_stack[stack_base + 0].as(String)
        bindings[name]? || 0
      end
      result


    when 11
      # expr -> expr PLUS expr (line 56)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l + r
      end
      result


    when 12
      # expr -> expr MINUS expr (line 57)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l - r
      end
      result


    when 13
      # expr -> expr STAR expr (line 58)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l * r
      end
      result


    when 14
      # expr -> expr SLASH expr (line 59)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l // r
      end
      result


    when 15
      # expr -> LPAREN expr RPAREN (line 60)
      result = value_stack[stack_base + 0]?
      result = begin
        e = value_stack[stack_base + 1].as(Int32)
        e
      end
      result


    else
      nil
    end
  end
end

{% if flag?(:use_logos_generated_lexer) %}

require "logos"
{% end %}
{% if flag?(:use_logos_generated_lexer) %}
Logos.define MinilangParserLogosToken do
  error_type Nil
  regex "let", :R0, priority: 13
  regex "print", :R1, priority: 12
  skip_regex "[ \\t\\r\\n]+", :R2, priority: 11
  regex "[0-9]+", :R3, priority: 10
  regex "[a-zA-Z_][a-zA-Z0-9_]*", :R4, priority: 9
  token "+", :R5, priority: 8
  token "-", :R6, priority: 7
  token "*", :R7, priority: 6
  token "/", :R8, priority: 5
  token "(", :R9, priority: 4
  token ")", :R10, priority: 3
  token "=", :R11, priority: 2
  token ";", :R12, priority: 1
end
{% end %}

class MinilangParserLexer
  include ::MinilangParserSemanticTypes::Lexer


  def diagnostic_source : String
    @input
  end
{% if flag?(:use_logos_generated_lexer) %}
  @logos_lexer : Logos::Lexer(MinilangParserLogosToken, String, Logos::NoExtras, Nil)? = nil
{% end %}

{% unless flag?(:use_logos_generated_lexer) %}
  YYLEX_TABLES = [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, 1, 1, -1,
    -1, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 1, -1, -1, -1,
    -1, -1, -1, -1, 2, 3, 4, 5, -1, 6, -1, 7,
    8, 8, 8, 8, 8, 8, 8, 8, 8, 8, -1, 9,
    -1, 10, -1, -1, -1, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, 11, 11, 11, 11, -1, -1, -1, -1, 11,
    -1, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
    12, 11, 11, 11, 13, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 1, 1, -1, -1, 1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 8, 8, 8, 8,
    8, 8, 8, 8, 8, 8, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1, -1,
    -1, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, 14, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1, -1,
    -1, -1, -1, -1, -1, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, -1, -1, -1, -1, 14,
    -1, 14, 14, 14, 14, 15, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, 14, -1, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 16, 14,
    14, 14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1, -1,
    -1, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, 14, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1, -1,
    -1, -1, -1, -1, -1, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, -1, -1, -1, -1, 14,
    -1, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 17, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, 14, -1, 14, 14, 14, 14, 14, 14, 14,
    14, 18, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1, -1,
    -1, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, 14, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1, -1,
    -1, -1, -1, -1, -1, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, -1, -1, -1, -1, 14,
    -1, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 19, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, 14, -1, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    20, 14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, -1, -1, -1, -1, -1, -1,
    -1, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, -1, -1, -1, -1, 14, -1, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ]
  YYLEX_ROW_WIDTH = 256
  YYLEX_ROW_MAP = [
    [] of Int32
  ]
  YYLEX_ACCEPTS = [
    [
    -1, 2, 9, 10, 7, 5, 6, 8, 3, 12, 11, 4,
    4, 4, 4, 4, 4, 0, 4, 4, 1
  ]
  ]
  YYLEX_ACCEPT_RULES = [
    [
    [] of Int32,
    [2],
    [9],
    [10],
    [7],
    [5],
    [6],
    [8],
    [3],
    [12],
    [11],
    [4],
    [4],
    [4],
    [4],
    [4],
    [4],
    [0, 4],
    [4],
    [4],
    [1, 4]
  ]
  ]

{% end %}
  YYLEX_STATE_COUNT = 1
  YYLEX_KIND = [1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
  YYLEX_LAYOUT = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  YYLEX_TOKEN = [MinilangParser::YYSYMBOL_let, MinilangParser::YYSYMBOL_print, -1, MinilangParser::YYSYMBOL_NUM, MinilangParser::YYSYMBOL_IDENT, MinilangParser::YYSYMBOL_PLUS, MinilangParser::YYSYMBOL_MINUS, MinilangParser::YYSYMBOL_STAR, MinilangParser::YYSYMBOL_SLASH, MinilangParser::YYSYMBOL_LPAREN, MinilangParser::YYSYMBOL_RPAREN, MinilangParser::YYSYMBOL_EQUALS, MinilangParser::YYSYMBOL_SEMI]
  YYLEX_VALUE_KIND = [3, 3, 0, 0, 3, 3, 3, 3, 3, 3, 3, 3, 3]
  YYLEX_KEYWORD = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]


  STATE_INITIAL = 0


  getter layout_text : String

  def layout_length : Int32
    @layout_text.bytesize
  end

  private def clear_layout : Nil
    @layout_text = ""
  end

  private def append_layout(start : Int32, length : Int32) : Nil
    @layout_text += String.new(@bytes[start, length])
  end

  def initialize(@input : String)
    @index = 0
    @bytes = @input.to_slice
    @length = @bytes.size
    @state = STATE_INITIAL
    @layout_text = ""

    @location_index = 0
    @line = 1
    @column = 1

  end

  def begin(state : Int32)
{% if flag?(:use_logos_generated_lexer) %}
    raise "Logos generated lexer currently supports only INITIAL state" unless state == STATE_INITIAL
    @state = state
{% else %}
    if state < 0 || state >= YYLEX_STATE_COUNT
      raise "Unknown lexer state: #{state}"
    end
    @state = state
{% end %}
  end

  def next_token : ::MinilangParserSemanticTypes::Token
    clear_layout
{% if flag?(:use_logos_generated_lexer) %}
    lexer = @logos_lexer ||= MinilangParserLogosToken.lexer(@input)
    loop do
      token = lexer.next
      return eof_token if token.is_a?(Iterator::Stop)

      result = token.as(Logos::Result(MinilangParserLogosToken, Nil))
      unless result.ok?

        bad = lexer.slice.to_slice.first?
        raise "Unexpected character: #{bad || 0_u8}"

      end

      span = lexer.span
      rule_index = logos_rule_index(result.unwrap)
      raise "Unexpected token: #{lexer.slice}" if rule_index < 0
      @index = span.end
      return build_token(rule_index, span.begin, span.end - span.begin)
    end
{% else %}
    scan_token(nil)
{% end %}
  end

  def next_token(profile : Lrama::Runtime::TokenProfile) : ::MinilangParserSemanticTypes::Token
{% if flag?(:use_logos_generated_lexer) %}
    raise "Logos generated lexer does not support token profiles"
{% else %}
    scan_token(profile)
{% end %}
  end

{% unless flag?(:use_logos_generated_lexer) %}
  def next_token_for(profile : Lrama::Runtime::TokenProfile) : ::MinilangParserSemanticTypes::Token
    next_token_with_fallback(profile)
  end


  private def scan_match(profile : Lrama::Runtime::TokenProfile?) : Tuple(Int32, Int32, Int32)
    start = @index
    dfa_state = 0
    last_accept = -1
    last_index = start
    table = YYLEX_TABLES[@state]
    row_map = YYLEX_ROW_MAP[@state]
    use_row_map = !row_map.empty?
    accept = YYLEX_ACCEPTS[@state]
    accept_rules = YYLEX_ACCEPT_RULES[@state]

    while @index < @length
      byte = @bytes[@index]
      byte_value = byte.to_i
      row_index = use_row_map ? row_map[dfa_state] : dfa_state
      next_state = table[row_index * YYLEX_ROW_WIDTH + byte_value]
      break if next_state < 0
      dfa_state = next_state
      @index += 1
      rule = if profile
        accepted_rule(accept_rules[dfa_state], profile)
      else
        accept[dfa_state]
      end
      if rule >= 0
        last_accept = rule
        last_index = @index
      end
    end
    {last_accept, last_index, start}
  end


  private def scan_token(profile : Lrama::Runtime::TokenProfile?) : ::MinilangParserSemanticTypes::Token
    clear_layout
    while @index < @length
      last_accept, last_index, start = scan_match(profile)

      if last_accept < 0

        byte = @bytes[start]
        raise "Unexpected character: #{byte}"

      end

      @index = last_index
      if YYLEX_KIND[last_accept] == 0
        append_layout(start, last_index - start) if YYLEX_LAYOUT[last_accept] == 1
        next
      end
      return build_token(last_accept, start, last_index - start)
    end

    eof_token
  end

  private def next_token_with_fallback(profile : Lrama::Runtime::TokenProfile) : ::MinilangParserSemanticTypes::Token
    saved_index = @index

    saved_location_index = @location_index
    saved_line = @line
    saved_column = @column

    clear_layout
    while @index < @length
      last_accept, last_index, start = scan_match(profile)
      if last_accept < 0
        @index = saved_index

        @location_index = saved_location_index
        @line = saved_line
        @column = saved_column

        clear_layout

        return next_token

      end
      @index = last_index
      if YYLEX_KIND[last_accept] == 0
        append_layout(start, last_index - start) if YYLEX_LAYOUT[last_accept] == 1
        next
      end
      return build_token(last_accept, start, last_index - start)
    end
    eof_token
  end

  private def accepted_rule(candidates : Array(Int32), profile : Lrama::Runtime::TokenProfile) : Int32
    candidates.each do |rule_index|
      if YYLEX_KIND[rule_index] == 0 || profile.includes?(YYLEX_TOKEN[rule_index])
        return rule_index
      end
    end
    -1
  end
{% end %}

{% if flag?(:use_logos_generated_lexer) %}
  private def logos_rule_index(token : MinilangParserLogosToken) : Int32
    case token
    when .r0?
      0
    when .r1?
      1
    when .r2?
      2
    when .r3?
      3
    when .r4?
      4
    when .r5?
      5
    when .r6?
      6
    when .r7?
      7
    when .r8?
      8
    when .r9?
      9
    when .r10?
      10
    when .r11?
      11
    when .r12?
      12
    else
      -1
    end
  end
{% end %}

  private def eof_token

    ::MinilangParserSemanticTypes::Token.new(MinilangParser::YYEOF, location: token_location(@length, 0), byte_start: @length, byte_end: @length)

  end


  private def token_location(start : Int32, length : Int32)
    advance_location(start)
    first_line, first_column = @line, @column
    advance_location(start + length)
    Lrama::Runtime::Location.new(first_line, first_column, @line, @column)
  end

  private def advance_location(finish : Int32) : Nil
    while @location_index < finish
      byte = @bytes[@location_index]
      if byte == 10
        @line += 1
        @column = 1
      elsif byte & 0xc0 != 0x80
        @column += 1
      end
      @location_index += 1
    end
  end


  private def build_token(rule_index : Int32, start : Int32, length : Int32)
    token_id = YYLEX_TOKEN[rule_index]

    location = token_location(start, length)



    if rule_index == 3
      text = String.new(@bytes[start, length])
      value = begin

        text.to_i32

      end
      return ::MinilangParserSemanticTypes::Token.new(token_id, value, location, byte_start: start, byte_end: start + length)
    end

    value_kind = YYLEX_VALUE_KIND[rule_index]
    if value_kind == 0
      return ::MinilangParserSemanticTypes::Token.new(token_id, location: location, byte_start: start, byte_end: start + length)
    end
    value =
      case value_kind
      when 1
        parse_int(start, length)
      when 2
        parse_float(start, length)
      when 3
        String.new(@bytes[start, length])
      when 4
        String.new(@bytes[start, length])
      when 5
        @bytes[start, length]
      else
        nil
      end
    ::MinilangParserSemanticTypes::Token.new(token_id, value, location, byte_start: start, byte_end: start + length)
  end



  private def parse_int(start : Int32, length : Int32)
    value = 0
    i = 0
    while i < length
      byte = @bytes[start + i]
      value = value * 10 + (byte - 48)
      i += 1
    end
    value
  end

  private def parse_float(start : Int32, length : Int32)
    String.new(@bytes[start, length]).to_f64
  end
end

class MinilangParser
  def self.run(io : IO = STDIN)
    input = io.gets_to_end
    parser = new
    parser.parse(MinilangParserLexer.new(input))
    parser
  end
end




bindings = {} of String => Int32
parser = MinilangParser.new(bindings)
status = parser.parse(MinilangParserLexer.new(STDIN.gets_to_end))
if status == 0
  puts "result=#{parser.result.inspect}"
else
  STDERR.print parser.render_diagnostics("<stdin>")
  exit 1
end
