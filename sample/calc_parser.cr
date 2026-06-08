

require "../src/lrama/runtime"



class CalcParser < Lrama::Runtime::Parser


  YYSYMBOL_YYEOF = 0

  YYSYMBOL_YYerror = 1

  YYSYMBOL_YYUNDEF = 2

  YYSYMBOL_LF = 3

  YYSYMBOL_NUM = 4

  YYSYMBOL_PLUS = 5

  YYSYMBOL_MINUS = 6

  YYSYMBOL_STAR = 7

  YYSYMBOL_SLASH = 8

  YYSYMBOL_LPAREN = 9

  YYSYMBOL_RPAREN = 10

  YYSYMBOL_YYACCEPT = 11

  YYSYMBOL_list = 12

  YYSYMBOL_expr = 13

  YYEMPTY = -2
  YYERROR = 1
  YYEOF = 0
  YYNTOKENS = 11

  YYPACT = [
    -5, 0, -5, -5, -5, 16, 7, 11, -5, 16, 16, 16,
    16, -5, 15, 15, -5, -5
  ]
  YYPGOTO = [-5, -5, -4]
  YYDEFACT = [
    2, 0, 1, 3, 5, 0, 0, 0, 4, 0, 0, 0,
    0, 10, 6, 7, 8, 9
  ]
  YYDEFGOTO = [0, 1, 6]
  YYTABLE = [
    2, 7, 0, 3, 4, 14, 15, 16, 17, 5, 8, 0,
    9, 10, 11, 12, 9, 10, 11, 12, 4, 13, 11, 12,
    0, 5
  ]
  YYCHECK = [
    0, 5, -1, 3, 4, 9, 10, 11, 12, 9, 3, -1,
    5, 6, 7, 8, 5, 6, 7, 8, 4, 10, 7, 8,
    -1, 9
  ]
  YYR1 = [0, 11, 12, 12, 12, 13, 13, 13, 13, 13, 13]
  YYR2 = [0, 2, 0, 2, 3, 1, 3, 3, 3, 3, 3]
  YYLAST = 25
  YYPACT_NINF = -5
  YYTABLE_NINF = -1
  YYFINAL = 2
  ERROR_RECOVERY = false
  HAS_LOCATIONS = false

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

  protected def token_name(sym : Int32) : String
    case sym

    when 0
      "0"

    when 1
      "256"

    when 2
      "257"

    when 3
      "258"

    when 4
      "259"

    when 5
      "260"

    when 6
      "261"

    when 7
      "262"

    when 8
      "263"

    when 9
      "264"

    when 10
      "265"

    when 11
      "0"

    when 12
      "1"

    when 13
      "2"

    else
      "token##{sym}"
    end
  end


  CST_ENABLED = false





  def reduce(rule : Int32, values : Array(Lrama::Runtime::Value), locations : Array(Lrama::Runtime::Location?)) : Lrama::Runtime::Value
    stack_base = values.size - yyr2[rule]
    case rule
    when 0
      nil

    when 1
      # $accept -> list YYEOF
      value_stack[stack_base + 1]?


    when 2
      # list -> %empty
      nil


    when 3
      # list -> list LF
      value_stack[stack_base + 1]?


    when 4
      # list -> list expr LF
      result = value_stack[stack_base + 2]?
       results << (value_stack[stack_base + 1]).as(Int32);
      result


    when 5
      # expr -> NUM
      value_stack[stack_base + 0]?


    when 6
      # expr -> expr PLUS expr
      result = value_stack[stack_base + 2]?
       result = (value_stack[stack_base + 0]).as(Int32) + (value_stack[stack_base + 2]).as(Int32);
      result


    when 7
      # expr -> expr MINUS expr
      result = value_stack[stack_base + 2]?
       result = (value_stack[stack_base + 0]).as(Int32) - (value_stack[stack_base + 2]).as(Int32);
      result


    when 8
      # expr -> expr STAR expr
      result = value_stack[stack_base + 2]?
       result = (value_stack[stack_base + 0]).as(Int32) * (value_stack[stack_base + 2]).as(Int32);
      result


    when 9
      # expr -> expr SLASH expr
      result = value_stack[stack_base + 2]?
       result = (value_stack[stack_base + 0]).as(Int32) / (value_stack[stack_base + 2]).as(Int32);
      result


    when 10
      # expr -> LPAREN expr RPAREN
      result = value_stack[stack_base + 2]?
       result = (value_stack[stack_base + 1]).as(Int32);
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
Logos.define CalcParserLogosToken do
  error_type Nil
  skip_regex "[ \\t]+", :R0
  regex "[0-9]+", :R1
  regex "\\n", :R2
  token "+", :R3
  token "-", :R4
  token "*", :R5
  token "/", :R6
  token "(", :R7
  token ")", :R8
end
{% end %}

class CalcParserLexer
  include Lrama::Runtime::Lexer

{% if flag?(:use_logos_generated_lexer) %}
  @logos_lexer : Logos::Lexer(CalcParserLogosToken, String, Logos::NoExtras, Nil)? = nil
{% end %}

  YYLEX_TABLES = [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, 1, 2, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 1, -1, -1, -1,
    -1, -1, -1, -1, 3, 4, 5, 6, -1, 7, -1, 8,
    9, 9, 9, 9, 9, 9, 9, 9, 9, 9, -1, -1,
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
    -1, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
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
    9, 9, 9, 9, 9, 9, 9, 9, 9, 9, -1, -1,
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
    -1, -1, -1, -1
  ]
  ]
  YYLEX_ROW_WIDTH = 256
  YYLEX_ROW_MAP = [
    [] of Int32
  ]
  YYLEX_ACCEPTS = [
    [-1, 0, 2, 7, 8, 5, 3, 4, 6, 1]
  ]
  YYLEX_STATE_COUNT = 1
  YYLEX_KIND = [0, 1, 1, 1, 1, 1, 1, 1, 1]
  YYLEX_TOKEN = [-1, CalcParser::YYSYMBOL_NUM, CalcParser::YYSYMBOL_LF, CalcParser::YYSYMBOL_PLUS, CalcParser::YYSYMBOL_MINUS, CalcParser::YYSYMBOL_STAR, CalcParser::YYSYMBOL_SLASH, CalcParser::YYSYMBOL_LPAREN, CalcParser::YYSYMBOL_RPAREN]
  YYLEX_VALUE_KIND = [0, 1, 0, 0, 0, 0, 0, 0, 0]
  YYLEX_KEYWORD = [0, 0, 0, 0, 0, 0, 0, 0, 0]


  STATE_INITIAL = 0


  def initialize(@input : String)
    @index = 0
    @bytes = @input.to_slice
    @length = @bytes.size
    @state = STATE_INITIAL
{% if flag?(:use_logos_generated_lexer) %}
    @logos_lexer = CalcParserLogosToken.lexer(@input)
{% end %}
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

  def next_token : Lrama::Runtime::Token
{% if flag?(:use_logos_generated_lexer) %}
    lexer = @logos_lexer || CalcParserLogosToken.lexer(@input)
    @logos_lexer = lexer
    loop do
      token = lexer.next
      return Lrama::Runtime::Token.new(CalcParser::YYEOF) if token.is_a?(Iterator::Stop)

      result = token.as(Logos::Result(CalcParserLogosToken, Nil))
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
    while @index < @length
      start = @index
      dfa_state = 0
      last_accept = -1
      last_index = start
      table = YYLEX_TABLES[@state]
      row_map = YYLEX_ROW_MAP[@state]
      use_row_map = !row_map.empty?
      accept = YYLEX_ACCEPTS[@state]

      while @index < @length
        byte = @bytes[@index]
        byte_value = byte.to_i
        row_index = use_row_map ? row_map[dfa_state] : dfa_state
        next_state = table[row_index * YYLEX_ROW_WIDTH + byte_value]
        break if next_state < 0
        dfa_state = next_state
        @index += 1
        rule = accept[dfa_state]
        if rule >= 0
          last_accept = rule
          last_index = @index
        end
      end

      if last_accept < 0
        byte = @bytes[start]
        raise "Unexpected character: #{byte}"
      end

      @index = last_index
      if YYLEX_KIND[last_accept] == 0
        next
      end
      return build_token(last_accept, start, last_index - start)
    end

    Lrama::Runtime::Token.new(CalcParser::YYEOF)
{% end %}
  end

{% if flag?(:use_logos_generated_lexer) %}
  private def logos_rule_index(token : CalcParserLogosToken) : Int32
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
    else
      -1
    end
  end
{% end %}

  private def build_token(rule_index : Int32, start : Int32, length : Int32)
    token_id = YYLEX_TOKEN[rule_index]

    value_kind = YYLEX_VALUE_KIND[rule_index]
    if value_kind == 0
      return Lrama::Runtime::Token.new(token_id)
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
    Lrama::Runtime::Token.new(token_id, value)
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
    value = 0.0
    i = 0
    while i < length
      byte = @bytes[start + i]
      break if byte == 46
      value = value * 10.0 + (byte - 48)
      i += 1
    end
    return value if i >= length
    i += 1
    scale = 0.1
    while i < length
      byte = @bytes[start + i]
      value += (byte - 48) * scale
      scale *= 0.1
      i += 1
    end
    value
  end
end

class CalcParser
  def self.run(io : IO = STDIN)
    input = io.gets_to_end
    parser = new
    parser.parse(CalcParserLexer.new(input))
    parser
  end
end




class CalcParser
  def results
    @results ||= [] of Int32
  end
end

if PROGRAM_NAME.ends_with?("calc_parser")
  if STDIN.tty?
    while (line = STDIN.gets)
      input = line.ends_with?('\n') ? line : "#{line}\n"
      parser = CalcParser.run(IO::Memory.new(input))
      parser.results.each { |value| puts "=> #{value}" }
    end
  else
    parser = CalcParser.run
    parser.results.each { |value| puts "=> #{value}" }
  end
end


