


require "../src/lrama/runtime"




struct IcalDiagnostic
  getter message : String
  getter location : Lrama::Runtime::Location?
  getter token : String?
  getter expected : Array(String)?

  def initialize(
    @message : String,
    @location : Lrama::Runtime::Location? = nil,
    @token : String? = nil,
    @expected : Array(String)? = nil,
  )
  end

  def format : String
    prefix = if location = @location
               "#{location.first_line}:#{location.first_column}-#{location.last_line}:#{location.last_column}"
             else
               "?"
             end
    details = [] of String
    details << "token=#{@token}" if @token
    if expected = @expected
      details << "expected=#{expected.join("|")}" unless expected.empty?
    end
    suffix = details.empty? ? "" : " (#{details.join(", ")})"
    "#{prefix}: #{@message}#{suffix}"
  end
end

class IcalParseOptions
  getter? strict : Bool

  def initialize(@strict : Bool = false)
  end
end

class IcalParseContext
  property document : IcalDocument?
  property shifts : Int32 = 0
  property reductions : Int32 = 0
  property reduce_length : Int32 = 0
  property popped_states : Int32 = 0
  property error_token_shifts : Int32 = 0
  property initial_actions : Int32 = 0
  property recovered_errors : Int32 = 0
  getter errors : Array(IcalDiagnostic)

  def initialize
    @errors = [] of IcalDiagnostic
  end

  def add_error(message : String, location : Lrama::Runtime::Location? = nil, token : String? = nil, expected : Array(String)? = nil) : Nil
    @errors << IcalDiagnostic.new(message, location, token, expected)
  end

  def ok? : Bool
    @errors.empty?
  end
end

class IcalParameter
  getter name : String
  getter values : Array(String)
  getter location : Lrama::Runtime::Location?

  def initialize(@name : String, @values : Array(String), @location : Lrama::Runtime::Location? = nil)
  end

  def format : String
    "#{@name}=#{@values.join(",")}"
  end
end

class IcalProperty
  getter name : String
  getter parameters : Array(IcalParameter)
  getter value : String
  getter location : Lrama::Runtime::Location?

  def initialize(
    @name : String,
    @parameters : Array(IcalParameter) = [] of IcalParameter,
    @value : String = "",
    @location : Lrama::Runtime::Location? = nil,
  )
  end

  def parameter(name : String) : IcalParameter?
    up = name.upcase
    @parameters.find { |param| param.name == up }
  end

  def to_s(io : IO) : Nil
    io << @name
    @parameters.each { |param| io << ";" << param.format }
    io << ':' << @value
  end

  def to_s : String
    String.build { |io| to_s(io) }
  end
end

class IcalBody
  getter entries : Array(IcalProperty | IcalComponent)

  def initialize
    @entries = [] of IcalProperty | IcalComponent
  end

  def add(entry : IcalProperty | IcalComponent) : Nil
    @entries << entry
  end

  def properties : Array(IcalProperty)
    @entries.compact_map { |entry| entry.is_a?(IcalProperty) ? entry : nil }
  end

  def components : Array(IcalComponent)
    @entries.compact_map { |entry| entry.is_a?(IcalComponent) ? entry : nil }
  end
end

class IcalComponent
  getter name : String
  getter name_location : Lrama::Runtime::Location?
  getter body : IcalBody
  getter location : Lrama::Runtime::Location?

  def initialize(
    @name : String,
    @name_location : Lrama::Runtime::Location? = nil,
    @body : IcalBody = IcalBody.new,
    @location : Lrama::Runtime::Location? = nil,
  )
  end

  def attach(body : IcalBody, location : Lrama::Runtime::Location?) : IcalComponent
    IcalComponent.new(@name, @name_location, body, location)
  end

  def properties : Array(IcalProperty)
    @body.properties
  end

  def components : Array(IcalComponent)
    @body.components
  end

  def property(name : String) : IcalProperty?
    up = name.upcase
    properties.find { |property| property.name == up }
  end

  def property_value(name : String) : String?
    property(name).try(&.value)
  end

  def property_values(name : String) : Array(String)
    up = name.upcase
    properties.select { |property| property.name == up }.map(&.value)
  end
end

class IcalDocument
  getter components : Array(IcalComponent)

  def initialize(@components : Array(IcalComponent) = [] of IcalComponent)
  end

  def calendars : Array(IcalComponent)
    @components.select { |component| component.name == "VCALENDAR" }
  end

  def find_components(name : String) : Array(IcalComponent)
    up = name.upcase
    found = [] of IcalComponent
    walk = uninitialized Proc(IcalComponent, Nil)
    walk = ->(component : IcalComponent) do
      if component.name == up
        found << component
      end
      component.components.each { |child| walk.call(child) }
    end
    @components.each { |component| walk.call(component) }
    found
  end
end

alias ComponentList = Array(IcalComponent)
alias ParameterList = Array(IcalParameter)
alias ValueList = Array(String)

def ical_print(_value : IcalComponent | IcalProperty) : Nil
end

def ical_destroy(_value : IcalComponent | IcalProperty) : Nil
end

def ical_error(context : IcalParseContext, message : String, location : Lrama::Runtime::Location?) : Nil
  context.add_error(message, location)
end

def ical_finalize(context : IcalParseContext, document : IcalDocument, options : IcalParseOptions, _location : Lrama::Runtime::Location?) : IcalDocument
  context.document = document
  if options.strict?
    unless document.components.any? { |component| component.name == "VCALENDAR" }
      context.add_error("document has no VCALENDAR component")
    end
    document.components.each do |component|
      if component.name != "VCALENDAR"
        context.add_error("top-level component #{component.name} is not VCALENDAR", component.name_location)
      end
    end
    document.find_components("VCALENDAR").each do |calendar|
      {"VERSION", "PRODID"}.each do |required|
        unless calendar.property(required)
          context.add_error("VCALENDAR is missing required property #{required}", calendar.name_location)
        end
      end
    end
    document.find_components("VEVENT").each do |event|
      {"UID", "DTSTAMP"}.each do |required|
        unless event.property(required)
          context.add_error("VEVENT is missing required property #{required}", event.name_location)
        end
      end
    end
    document.find_components("VTODO").each do |todo|
      {"UID", "DTSTAMP"}.each do |required|
        unless todo.property(required)
          context.add_error("VTODO is missing required property #{required}", todo.name_location)
        end
      end
    end
    document.find_components("VALARM").each do |alarm|
      {"ACTION", "TRIGGER"}.each do |required|
        unless alarm.property(required)
          context.add_error("VALARM is missing required property #{required}", alarm.name_location)
        end
      end
    end
    document.find_components("VTIMEZONE").each do |zone|
      unless zone.property("TZID")
        context.add_error("VTIMEZONE is missing required property TZID", zone.name_location)
      end
    end
  end
  document
end

def ical_decode_escape(raw : String) : String
  case raw
  when "\\n", "\\N" then "\n"
  when "\\,"       then ","
  when "\\;"       then ";"
  when "\\\\"      then "\\"
  else                  raw[1..]? || raw
  end
end

def ical_unquote(raw : String) : String
  inner = raw.size >= 2 ? raw[1...-1] : raw
  inner.gsub(/\\"/, "\"").gsub(/\\\\/, "\\")
end

def ical_divide(context : IcalParseContext, left : Int32, right : Int32, location : Lrama::Runtime::Location?) : Int32
  if right == 0
    ical_error(context, "division by zero in X-LRAMA-EXPR", location)
    0
  else
    left // right
  end
end

def ical_modulo(context : IcalParseContext, left : Int32, right : Int32, location : Lrama::Runtime::Location?) : Int32
  if right == 0
    ical_error(context, "modulo by zero in X-LRAMA-EXPR", location)
    0
  else
    left % right
  end
end

def ical_power(left : Int32, right : Int32) : Int32
  return 0 if right < 0
  result = 1
  right.times { result *= left }
  result
end

def ical_after_shift(context : IcalParseContext, _options : IcalParseOptions) : Nil
  context.shifts += 1
end

def ical_before_reduce(_length : Int32, context : IcalParseContext, _options : IcalParseOptions) : Nil
  context.reductions += 1
end

def ical_after_reduce(length : Int32, context : IcalParseContext, _options : IcalParseOptions) : Nil
  context.reduce_length += length
end

def ical_after_shift_error_token(context : IcalParseContext, _options : IcalParseOptions) : Nil
  context.error_token_shifts += 1
end

def ical_after_pop_stack(length : Int32, context : IcalParseContext, _options : IcalParseOptions) : Nil
  context.popped_states += length
end




module IcalParserSemanticTypes
  alias Value = Lrama::Runtime::Value | ComponentList | IcalBody | IcalComponent | IcalDocument | IcalParameter | IcalProperty | ParameterList | ValueList
  alias Token = Lrama::Runtime::TypedToken(Value)
  alias Lexer = Lrama::Runtime::TypedLexer(Value)
end

class IcalParser < Lrama::Runtime::TypedParser(::IcalParserSemanticTypes::Value)

  getter context : IcalParseContext

  getter options : IcalParseOptions


  YYSYMBOL_YYEOF = 0

  YYSYMBOL_YYerror = 1

  YYSYMBOL_YYUNDEF = 2

  YYSYMBOL_BEGIN = 3

  YYSYMBOL_END = 4

  YYSYMBOL_EXPR_PROPERTY = 5

  YYSYMBOL_IDENT = 6

  YYSYMBOL_QSTRING = 7

  YYSYMBOL_ESCAPE = 8

  YYSYMBOL_BACKSLASH = 9

  YYSYMBOL_DQUOTE = 10

  YYSYMBOL_INTEGER = 11

  YYSYMBOL_TEXT = 12

  YYSYMBOL_NEWLINE = 13

  YYSYMBOL_COLON = 14

  YYSYMBOL_SEMICOLON = 15

  YYSYMBOL_COMMA = 16

  YYSYMBOL_EQUALS = 17

  YYSYMBOL_PLUS = 18

  YYSYMBOL_MINUS = 19

  YYSYMBOL_STAR = 20

  YYSYMBOL_SLASH = 21

  YYSYMBOL_PERCENT = 22

  YYSYMBOL_CARET = 23

  YYSYMBOL_LPAREN = 24

  YYSYMBOL_RPAREN = 25

  YYSYMBOL_LESS = 26

  YYSYMBOL_GREATER = 27

  YYSYMBOL_CrgPrecUminus = 28

  YYSYMBOL_YYACCEPT = 29

  YYSYMBOL_document = 30

  YYSYMBOL_ical_objects = 31

  YYSYMBOL_ical_object = 32

  YYSYMBOL_component = 33

  YYSYMBOL_component_open = 34

  YYSYMBOL_component_end = 35

  YYSYMBOL_component_body = 36

  YYSYMBOL_property_line = 37

  YYSYMBOL_expr_property_line = 38

  YYSYMBOL_property_name = 39

  YYSYMBOL_component_name = 40

  YYSYMBOL_parameters = 41

  YYSYMBOL_parameter_list = 42

  YYSYMBOL_crg_inst_assignment = 43

  YYSYMBOL_parameter = 44

  YYSYMBOL_parameter_name = 45

  YYSYMBOL_parameter_values = 46

  YYSYMBOL_parameter_value = 47

  YYSYMBOL_parameter_text = 48

  YYSYMBOL_property_value = 49

  YYSYMBOL_crg_inst_value_sequence = 50

  YYSYMBOL_param_atom = 51

  YYSYMBOL_value_token = 52

  YYSYMBOL_expr = 53

  YYEMPTY = -2
  YYERROR = 1
  YYEOF = 0
  YYUNDEF = 2
  YYNTOKENS = 29

  YYPACT = [
    13, 18, 37, 125, -41, -41, -41, 32, -41, 26, -41, -41,
    30, -41, 28, -41, 29, 38, 39, -41, -41, -41, -41, -41,
    -41, 39, -41, -41, 32, 47, 49, 67, 69, -41, 68, -41,
    -41, 72, 103, 3, -41, 47, 53, -41, 103, 103, 97, -41,
    -41, -41, -41, -41, -41, -41, -41, -41, -41, -41, -41, -41,
    -41, -41, -41, -41, -41, -41, -41, -41, -41, -41, -41, 79,
    3, -41, -41, -41, -41, 81, -41, 82, -41, 75, 124, -41,
    103, 103, 103, 103, 103, 103, 103, 103, -41, -41, 53, -41,
    -41, 46, 46, 75, 75, 75, 75, 134, 134, -41, -41, 128,
    98, -41, 32, 100, -41
  ]
  YYPGOTO = [
    -41, -41, -41, 108, -12, -11, 14, 24, -41, -41, -41, -26,
    110, -41, -41, 95, -41, -41, 43, -41, -41, -41, -39, 76,
    -40
  ]
  YYDEFACT = [
    0, 0, 0, 0, 3, 7, 11, 0, 1, 0, 5, 4,
    0, 20, 0, 6, 0, 0, 21, 19, 14, 13, 8, 12,
    17, 21, 9, 15, 0, 0, 0, 0, 0, 27, 22, 26,
    23, 0, 0, 34, 10, 0, 0, 63, 0, 0, 0, 43,
    44, 45, 38, 61, 41, 42, 62, 40, 39, 58, 59, 60,
    46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 0,
    37, 57, 35, 24, 30, 25, 28, 31, 32, 69, 0, 18,
    0, 0, 0, 0, 0, 0, 0, 0, 16, 36, 0, 33,
    71, 64, 65, 66, 67, 68, 70, 72, 73, 29, 11, 0,
    0, 8, 0, 0, 10
  ]
  YYDEFGOTO = [
    0, 2, 3, 4, 5, 6, 22, 12, 23, 24, 25, 14,
    30, 34, 35, 36, 37, 77, 78, 79, 71, 72, 73, 74,
    46
  ]
  YYTABLE = [
    21, 106, 32, 80, 81, 82, 47, 48, 49, 50, 51, 52,
    53, 54, 55, 56, 1, 57, 58, 59, 60, 61, 62, 63,
    64, 65, 66, 67, 68, 69, 70, 16, 7, 1, 17, 18,
    19, 8, 13, 15, 95, 26, 27, 20, 97, 98, 99, 100,
    101, 102, 103, 104, 28, 33, 29, 80, 47, 48, 49, 50,
    76, 52, 53, 38, 55, 56, 86, 87, 88, 89, 60, 61,
    62, 63, 64, 65, 66, 67, 68, 69, 70, 39, 40, 41,
    111, 47, 48, 49, 50, 42, 52, 53, 92, 55, 56, 21,
    106, 94, 89, 60, 61, 62, 63, 64, 65, 66, 67, 68,
    69, 70, 83, 11, 110, 112, 43, 84, 85, 86, 87, 88,
    89, 109, 44, 90, 91, -2, 9, 45, 1, 16, 107, 1,
    108, 18, 19, 31, 75, 105, 10, 0, 0, 20, 84, 85,
    86, 87, 88, 89, 93, 96, 90, 91, 84, 85, 86, 87,
    88, 89, 0, 0, -3, -3
  ]
  YYCHECK = [
    12, 12, 28, 42, 44, 45, 3, 4, 5, 6, 7, 8,
    9, 10, 11, 12, 3, 14, 15, 16, 17, 18, 19, 20,
    21, 22, 23, 24, 25, 26, 27, 1, 14, 3, 4, 5,
    6, 0, 6, 13, 79, 13, 13, 13, 84, 85, 86, 87,
    88, 89, 90, 91, 14, 6, 15, 94, 3, 4, 5, 6,
    7, 8, 9, 14, 11, 12, 20, 21, 22, 23, 17, 18,
    19, 20, 21, 22, 23, 24, 25, 26, 27, 14, 13, 15,
    110, 3, 4, 5, 6, 17, 8, 9, 13, 11, 12, 107,
    107, 16, 23, 17, 18, 19, 20, 21, 22, 23, 24, 25,
    26, 27, 13, 3, 14, 13, 11, 18, 19, 20, 21, 22,
    23, 107, 19, 26, 27, 0, 1, 24, 3, 1, 106, 3,
    4, 5, 6, 25, 41, 94, 13, -1, -1, 13, 18, 19,
    20, 21, 22, 23, 72, 25, 26, 27, 18, 19, 20, 21,
    22, 23, -1, -1, 26, 27
  ]
  YYR1 = [
    0, 29, 30, 31, 31, 31, 31, 32, 33, 34, 35, 36,
    36, 36, 36, 36, 37, 37, 38, 39, 40, 41, 41, 42,
    42, 43, 44, 45, 46, 46, 47, 47, 48, 48, 49, 50,
    50, 49, 51, 51, 51, 51, 51, 51, 51, 51, 51, 51,
    51, 51, 51, 51, 51, 51, 51, 51, 51, 52, 52, 52,
    52, 52, 52, 53, 53, 53, 53, 53, 53, 53, 53, 53,
    53, 53
  ]
  YYR2 = [
    0, 2, 1, 1, 2, 2, 3, 1, 3, 4, 4, 0,
    2, 2, 2, 3, 5, 1, 5, 1, 1, 0, 2, 1,
    3, 3, 1, 1, 1, 3, 1, 1, 1, 2, 0, 1,
    2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 3, 3, 3, 3, 3, 2, 3, 3,
    3, 3
  ]
  YYLAST = 161
  YYPACT_NINF = -41
  YYTABLE_NINF = -3
  YYFINAL = 8
  STATE_TOKEN_PROFILES = [
    [3],
    [14],
    [0],
    [0, 1, 3, 13],
    [0, 1, 3, 13],
    [0, 1, 3, 13],
    [1, 3, 4, 5, 6, 13],
    [6],
    [] of Int32,
    [13],
    [0, 1, 3, 13],
    [0, 1, 3, 13],
    [1, 3, 4, 5, 6, 13],
    [13],
    [13],
    [0, 1, 3, 13],
    [13],
    [14],
    [14, 15],
    [14, 15],
    [1, 3, 4, 5, 6, 13],
    [1, 3, 4, 5, 6, 13],
    [0, 1, 3, 13],
    [1, 3, 4, 5, 6, 13],
    [1, 3, 4, 5, 6, 13],
    [14, 15],
    [1, 3, 4, 5, 6, 13],
    [1, 3, 4, 5, 6, 13],
    [6],
    [6],
    [14],
    [14],
    [13],
    [17],
    [14, 15],
    [14, 15],
    [14, 15],
    [17],
    [11, 19, 24],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [0, 1, 3, 13],
    [6],
    [
    3, 4, 5, 6, 7, 8, 9, 11, 12, 17, 18, 19,
    20, 21, 22, 23, 24, 25, 26, 27
  ],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [11, 19, 24],
    [11, 19, 24],
    [13, 18, 19, 20, 21, 22, 23, 26, 27],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [13],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [14, 15],
    [14, 15, 16],
    [14, 15, 16],
    [14, 15, 16],
    [
    3, 4, 5, 6, 8, 9, 11, 12, 14, 15, 16, 17,
    18, 19, 20, 21, 22, 23, 24, 25, 26, 27
  ],
    [
    3, 4, 5, 6, 8, 9, 11, 12, 14, 15, 16, 17,
    18, 19, 20, 21, 22, 23, 24, 25, 26, 27
  ],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [18, 19, 20, 21, 22, 23, 25, 26, 27],
    [1, 3, 4, 5, 6, 13],
    [11, 19, 24],
    [11, 19, 24],
    [11, 19, 24],
    [11, 19, 24],
    [11, 19, 24],
    [11, 19, 24],
    [11, 19, 24],
    [11, 19, 24],
    [1, 3, 4, 5, 6, 13],
    [
    3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
    15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
    27
  ],
    [
    3, 4, 5, 6, 7, 8, 9, 11, 12, 17, 18, 19,
    20, 21, 22, 23, 24, 25, 26, 27
  ],
    [
    3, 4, 5, 6, 8, 9, 11, 12, 14, 15, 16, 17,
    18, 19, 20, 21, 22, 23, 24, 25, 26, 27
  ],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25, 26, 27],
    [13, 18, 19, 20, 21, 22, 23, 25],
    [13, 18, 19, 20, 21, 22, 23, 25],
    [14, 15, 16],
    [1, 3, 4, 5, 6, 13],
    [1, 3, 4, 5, 6, 13],
    [14],
    [1, 3, 4, 5, 6, 13],
    [6],
    [13],
    [1, 3, 4, 5, 6, 13]
  ]
  ON_ERROR_REDUCE_RULES = [
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0
  ]
  ERROR_RECOVERY = true
  HAS_LOCATIONS = true
  LAC_ENABLED = true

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

    state_token_profile(state)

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




  def result : IcalDocument?
    super.as?(IcalDocument)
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
      "BEGIN"

    when 4
      "END"

    when 5
      "EXPR_PROPERTY"

    when 6
      "IDENT"

    when 7
      "QSTRING"

    when 8
      "ESCAPE"

    when 9
      "BACKSLASH"

    when 10
      "DQUOTE"

    when 11
      "INTEGER"

    when 12
      "TEXT"

    when 13
      "NEWLINE"

    when 14
      "COLON"

    when 15
      "SEMICOLON"

    when 16
      "COMMA"

    when 17
      "EQUALS"

    when 18
      "PLUS"

    when 19
      "MINUS"

    when 20
      "STAR"

    when 21
      "SLASH"

    when 22
      "PERCENT"

    when 23
      "CARET"

    when 24
      "LPAREN"

    when 25
      "RPAREN"

    when 26
      "LESS"

    when 27
      "GREATER"

    when 28
      "CrgPrecUminus"

    when 29
      "$accept"

    when 30
      "document"

    when 31
      "ical_objects"

    when 32
      "ical_object"

    when 33
      "component"

    when 34
      "component_open"

    when 35
      "component_end"

    when 36
      "component_body"

    when 37
      "property_line"

    when 38
      "expr_property_line"

    when 39
      "property_name"

    when 40
      "component_name"

    when 41
      "parameters"

    when 42
      "parameter_list"

    when 43
      "crg_inst_assignment"

    when 44
      "parameter"

    when 45
      "parameter_name"

    when 46
      "parameter_values"

    when 47
      "parameter_value"

    when 48
      "parameter_text"

    when 49
      "property_value"

    when 50
      "crg_inst_value_sequence"

    when 51
      "param_atom"

    when 52
      "value_token"

    when 53
      "expr"

    else
      "token##{sym}"
    end
  end


  CST_ENABLED = false



  def initialize(@context : IcalParseContext, @options : IcalParseOptions, @debug : Bool = false)
    super(@debug)
  end




  protected def build_repair_token(sym : Int32) : ::IcalParserSemanticTypes::Token
    case sym

    when YYSYMBOL_BEGIN
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_END
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_EXPR_PROPERTY
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_IDENT
      value = nil
      location = nil
       value = "X-REPAIRED";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_QSTRING
      value = nil
      location = nil
       value = "\"\"";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_ESCAPE
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_BACKSLASH
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_DQUOTE
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_INTEGER
      value = nil
      location = nil
       value = 1;
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_TEXT
      value = nil
      location = nil
       value = "?";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_NEWLINE
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_COLON
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_SEMICOLON
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_COMMA
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_EQUALS
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_PLUS
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_MINUS
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_STAR
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_SLASH
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_PERCENT
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_CARET
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_LPAREN
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_RPAREN
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_LESS
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_GREATER
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_component_end
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_property_name
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_component_name
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_parameter_name
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_parameter_value
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_parameter_text
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_property_value
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_crg_inst_value_sequence
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_param_atom
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_value_token
      value = nil
      location = nil
       value = "";
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    when YYSYMBOL_expr
      value = nil
      location = nil
       value = 0;
      return ::IcalParserSemanticTypes::Token.new(sym, value, location)


    else
      ::IcalParserSemanticTypes::Token.new(sym)
    end
  end


  protected def runtime_after_shift() : Nil
    ical_after_shift(context, options)
  end
  protected def runtime_before_reduce(length : Int32) : Nil
    ical_before_reduce(length, context, options)
  end
  protected def runtime_after_reduce(length : Int32) : Nil
    ical_after_reduce(length, context, options)
  end
  protected def runtime_after_shift_error_token() : Nil
    ical_after_shift_error_token(context, options)
  end
  protected def runtime_after_pop_stack(length : Int32) : Nil
    ical_after_pop_stack(length, context, options)
  end
  protected def runtime_initial_action : Nil
    value = nil.as(::IcalParserSemanticTypes::Value)
    location = initial_location
context.initial_actions += 1
location = Lrama::Runtime::Location.new(1, 1, 1, 1)
    self.initial_location = location
  end


  def reduce(rule : Int32, values : Array(::IcalParserSemanticTypes::Value), locations : Array(Lrama::Runtime::Location?)) : ::IcalParserSemanticTypes::Value
    stack_base = values.size - yyr2[rule]
    case rule
    when 0
      nil

    when 1
      # $accept -> document YYEOF (line 402)
      result = value_stack[stack_base + 0]?
      result


    when 2
      # document -> ical_objects (line 412)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        objects = value_stack[stack_base + 0].as(ComponentList)
        document = IcalDocument.new(objects)
        ical_finalize(context, document, options, location)
      end
      self.reduction_location = location
      result


    when 3
      # ical_objects -> ical_object (line 419)
      result = value_stack[stack_base + 0]?
      result = begin
        o = value_stack[stack_base + 0].as(IcalComponent)
        [o]
      end
      result


    when 4
      # ical_objects -> ical_objects ical_object (line 420)
      result = value_stack[stack_base + 0]?
      result = begin
        list = value_stack[stack_base + 0].as(ComponentList)
        o = value_stack[stack_base + 1].as(IcalComponent)
        list << o
        list
      end
      result


    when 5
      # ical_objects -> ical_objects NEWLINE (line 424)
      result = value_stack[stack_base + 0]?
      result = begin
        list = value_stack[stack_base + 0].as(ComponentList)
        list
      end
      result


    when 6
      # ical_objects -> ical_objects YYerror NEWLINE (line 425)
      result = value_stack[stack_base + 0]?
      result = begin
        list = value_stack[stack_base + 0].as(ComponentList)
        context.recovered_errors += 1
        list
      end
      result


    when 7
      # ical_object -> component (line 432)
      result = value_stack[stack_base + 0]?
      result = begin
        c = value_stack[stack_base + 0].as(IcalComponent)
        c
      end
      result


    when 8
      # component -> component_open component_body component_end (line 436)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        open = value_stack[stack_base + 0].as(IcalComponent)
        body = value_stack[stack_base + 1].as(IcalBody)
        close_name = value_stack[stack_base + 2].as(String)
        unless open.name == close_name
          ical_error(context, "component #{open.name} closed by #{close_name}", location)
        end
        open.attach(body, location)
      end
      self.reduction_location = location
      result


    when 9
      # component_open -> BEGIN COLON component_name NEWLINE (line 445)
      result = value_stack[stack_base + 0]?
      result = begin
        name = value_stack[stack_base + 2].as(String)
        IcalComponent.new(name, location_stack[stack_base + 2])
      end
      result


    when 10
      # component_end -> END COLON component_name NEWLINE (line 449)
      result = value_stack[stack_base + 0]?
      result = begin
        name = value_stack[stack_base + 2].as(String)
        name
      end
      result


    when 11
      # component_body -> ε (line 453)
      result = nil
      result = begin
        IcalBody.new
      end
      result


    when 12
      # component_body -> component_body property_line (line 454)
      result = value_stack[stack_base + 0]?
      result = begin
        body = value_stack[stack_base + 0].as(IcalBody)
        p = value_stack[stack_base + 1].as(IcalProperty)
        body.add(p)
        body
      end
      result


    when 13
      # component_body -> component_body component (line 458)
      result = value_stack[stack_base + 0]?
      result = begin
        body = value_stack[stack_base + 0].as(IcalBody)
        c = value_stack[stack_base + 1].as(IcalComponent)
        body.add(c)
        body
      end
      result


    when 14
      # component_body -> component_body NEWLINE (line 462)
      result = value_stack[stack_base + 0]?
      result = begin
        body = value_stack[stack_base + 0].as(IcalBody)
        body
      end
      result


    when 15
      # component_body -> component_body YYerror NEWLINE (line 463)
      result = value_stack[stack_base + 0]?
      result = begin
        body = value_stack[stack_base + 0].as(IcalBody)
        context.recovered_errors += 1
        body
      end
      result


    when 16
      # property_line -> property_name parameters COLON property_value NEWLINE (line 470)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        prop = value_stack[stack_base + 0].as(String)
        params = value_stack[stack_base + 1].as(ParameterList)
        value = value_stack[stack_base + 3].as(String)
        IcalProperty.new(prop, params, value, location)
      end
      self.reduction_location = location
      result


    when 17
      # property_line -> expr_property_line (line 471)
      result = value_stack[stack_base + 0]?
      result = begin
        line = value_stack[stack_base + 0].as(IcalProperty)
        line
      end
      result


    when 18
      # expr_property_line -> EXPR_PROPERTY parameters COLON expr NEWLINE (line 475)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        params = value_stack[stack_base + 1].as(ParameterList)
        value = value_stack[stack_base + 3].as(Int32)
        IcalProperty.new("X-LRAMA-EXPR", params, value.to_s, location)
      end
      self.reduction_location = location
      result


    when 19
      # property_name -> IDENT (line 479)
      result = value_stack[stack_base + 0]?
      result = begin
        id = value_stack[stack_base + 0].as(String)
        id.upcase
      end
      result


    when 20
      # component_name -> IDENT (line 483)
      result = value_stack[stack_base + 0]?
      result = begin
        id = value_stack[stack_base + 0].as(String)
        id.upcase
      end
      result


    when 21
      # parameters -> ε (line 487)
      result = nil
      result = begin
        [] of IcalParameter
      end
      result


    when 22
      # parameters -> SEMICOLON parameter_list (line 488)
      result = value_stack[stack_base + 0]?
      result = begin
        list = value_stack[stack_base + 1].as(ParameterList)
        list
      end
      result


    when 23
      # parameter_list -> parameter (line 492)
      result = value_stack[stack_base + 0]?
      result = begin
        p = value_stack[stack_base + 0].as(IcalParameter)
        [p]
      end
      result


    when 24
      # parameter_list -> parameter_list SEMICOLON parameter (line 493)
      result = value_stack[stack_base + 0]?
      result = begin
        list = value_stack[stack_base + 0].as(ParameterList)
        p = value_stack[stack_base + 2].as(IcalParameter)
        list << p
        list
      end
      result


    when 25
      # crg_inst_assignment -> parameter_name EQUALS parameter_values (line 500)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        n = value_stack[stack_base + 0].as(String)
        v = value_stack[stack_base + 2].as(ValueList)
        IcalParameter.new(n, v, location)
      end
      self.reduction_location = location
      result


    when 26
      # parameter -> crg_inst_assignment (line 500)
      result = value_stack[stack_base + 0]?
      result = begin
        p = value_stack[stack_base + 0].as(IcalParameter)
        p
      end
      result


    when 27
      # parameter_name -> IDENT (line 504)
      result = value_stack[stack_base + 0]?
      result = begin
        id = value_stack[stack_base + 0].as(String)
        id.upcase
      end
      result


    when 28
      # parameter_values -> parameter_value (line 508)
      result = value_stack[stack_base + 0]?
      result = begin
        v = value_stack[stack_base + 0].as(String)
        [v]
      end
      result


    when 29
      # parameter_values -> parameter_values COMMA parameter_value (line 509)
      result = value_stack[stack_base + 0]?
      result = begin
        list = value_stack[stack_base + 0].as(ValueList)
        v = value_stack[stack_base + 2].as(String)
        list << v
        list
      end
      result


    when 30
      # parameter_value -> QSTRING (line 516)
      result = value_stack[stack_base + 0]?
      result = begin
        q = value_stack[stack_base + 0].as(String)
        ical_unquote(q)
      end
      result


    when 31
      # parameter_value -> parameter_text (line 517)
      result = value_stack[stack_base + 0]?
      result = begin
        text = value_stack[stack_base + 0].as(String)
        text
      end
      result


    when 32
      # parameter_text -> param_atom (line 521)
      result = value_stack[stack_base + 0]?
      result = begin
        atom = value_stack[stack_base + 0].as(String)
        atom
      end
      result


    when 33
      # parameter_text -> parameter_text param_atom (line 522)
      result = value_stack[stack_base + 0]?
      result = begin
        head = value_stack[stack_base + 0].as(String)
        atom = value_stack[stack_base + 1].as(String)
        head + atom
      end
      result


    when 34
      # property_value -> ε (line 526)
      result = nil
      result = begin
        ""
      end
      result


    when 35
      # crg_inst_value_sequence -> value_token (line 527)
      result = value_stack[stack_base + 0]?
      result = begin
        x = value_stack[stack_base + 0].as(String)
        x
      end
      result


    when 36
      # crg_inst_value_sequence -> crg_inst_value_sequence value_token (line 404)
      result = value_stack[stack_base + 0]?
      result = begin
        head = value_stack[stack_base + 0].as(String)
        tail = value_stack[stack_base + 1].as(String)
        head + tail
      end
      result


    when 37
      # property_value -> crg_inst_value_sequence (line 527)
      result = value_stack[stack_base + 0]?
      result = begin
        value = value_stack[stack_base + 0].as(String)
        value
      end
      result


    when 38
      # param_atom -> IDENT (line 531)
      result = value_stack[stack_base + 0]?
      result = begin
        i = value_stack[stack_base + 0].as(String)
        i
      end
      result


    when 39
      # param_atom -> TEXT (line 532)
      result = value_stack[stack_base + 0]?
      result = begin
        t = value_stack[stack_base + 0].as(String)
        t
      end
      result


    when 40
      # param_atom -> INTEGER (line 533)
      result = value_stack[stack_base + 0]?
      result = begin
        n = value_stack[stack_base + 0].as(Int32)
        n.to_s
      end
      result


    when 41
      # param_atom -> ESCAPE (line 534)
      result = value_stack[stack_base + 0]?
      result = begin
        e = value_stack[stack_base + 0].as(String)
        ical_decode_escape(e)
      end
      result


    when 42
      # param_atom -> BACKSLASH (line 535)
      result = value_stack[stack_base + 0]?
      result = begin
        "\\"
      end
      result


    when 43
      # param_atom -> BEGIN (line 536)
      result = value_stack[stack_base + 0]?
      result = begin
        "BEGIN"
      end
      result


    when 44
      # param_atom -> END (line 537)
      result = value_stack[stack_base + 0]?
      result = begin
        "END"
      end
      result


    when 45
      # param_atom -> EXPR_PROPERTY (line 538)
      result = value_stack[stack_base + 0]?
      result = begin
        "X-LRAMA-EXPR"
      end
      result


    when 46
      # param_atom -> EQUALS (line 539)
      result = value_stack[stack_base + 0]?
      result = begin
        "="
      end
      result


    when 47
      # param_atom -> PLUS (line 540)
      result = value_stack[stack_base + 0]?
      result = begin
        "+"
      end
      result


    when 48
      # param_atom -> MINUS (line 541)
      result = value_stack[stack_base + 0]?
      result = begin
        "-"
      end
      result


    when 49
      # param_atom -> STAR (line 542)
      result = value_stack[stack_base + 0]?
      result = begin
        "*"
      end
      result


    when 50
      # param_atom -> SLASH (line 543)
      result = value_stack[stack_base + 0]?
      result = begin
        "/"
      end
      result


    when 51
      # param_atom -> PERCENT (line 544)
      result = value_stack[stack_base + 0]?
      result = begin
        "%"
      end
      result


    when 52
      # param_atom -> CARET (line 545)
      result = value_stack[stack_base + 0]?
      result = begin
        "^"
      end
      result


    when 53
      # param_atom -> LPAREN (line 546)
      result = value_stack[stack_base + 0]?
      result = begin
        "("
      end
      result


    when 54
      # param_atom -> RPAREN (line 547)
      result = value_stack[stack_base + 0]?
      result = begin
        ")"
      end
      result


    when 55
      # param_atom -> LESS (line 548)
      result = value_stack[stack_base + 0]?
      result = begin
        "<"
      end
      result


    when 56
      # param_atom -> GREATER (line 549)
      result = value_stack[stack_base + 0]?
      result = begin
        ">"
      end
      result


    when 57
      # value_token -> param_atom (line 553)
      result = value_stack[stack_base + 0]?
      result = begin
        atom = value_stack[stack_base + 0].as(String)
        atom
      end
      result


    when 58
      # value_token -> COLON (line 554)
      result = value_stack[stack_base + 0]?
      result = begin
        ":"
      end
      result


    when 59
      # value_token -> SEMICOLON (line 555)
      result = value_stack[stack_base + 0]?
      result = begin
        ";"
      end
      result


    when 60
      # value_token -> COMMA (line 556)
      result = value_stack[stack_base + 0]?
      result = begin
        ","
      end
      result


    when 61
      # value_token -> QSTRING (line 557)
      result = value_stack[stack_base + 0]?
      result = begin
        q = value_stack[stack_base + 0].as(String)
        q
      end
      result


    when 62
      # value_token -> DQUOTE (line 558)
      result = value_stack[stack_base + 0]?
      result = begin
        "\""
      end
      result


    when 63
      # expr -> INTEGER (line 562)
      result = value_stack[stack_base + 0]?
      result = begin
        n = value_stack[stack_base + 0].as(Int32)
        n
      end
      result


    when 64
      # expr -> expr PLUS expr (line 563)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l + r
      end
      result


    when 65
      # expr -> expr MINUS expr (line 564)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l - r
      end
      result


    when 66
      # expr -> expr STAR expr (line 565)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l * r
      end
      result


    when 67
      # expr -> expr SLASH expr (line 566)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        ical_divide(context, l, r, location)
      end
      self.reduction_location = location
      result


    when 68
      # expr -> expr PERCENT expr (line 567)
      result = value_stack[stack_base + 0]?
      location = reduce_location(rule, locations)
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        ical_modulo(context, l, r, location)
      end
      self.reduction_location = location
      result


    when 69
      # expr -> MINUS expr (line 568)
      result = value_stack[stack_base + 0]?
      result = begin
        e = value_stack[stack_base + 1].as(Int32)
        -e
      end
      result


    when 70
      # expr -> expr CARET expr (line 569)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        ical_power(l, r)
      end
      result


    when 71
      # expr -> LPAREN expr RPAREN (line 570)
      result = value_stack[stack_base + 0]?
      result = begin
        e = value_stack[stack_base + 1].as(Int32)
        e
      end
      result


    when 72
      # expr -> expr LESS expr (line 571)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l < r ? 1 : 0
      end
      result


    when 73
      # expr -> expr GREATER expr (line 572)
      result = value_stack[stack_base + 0]?
      result = begin
        l = value_stack[stack_base + 0].as(Int32)
        r = value_stack[stack_base + 2].as(Int32)
        l > r ? 1 : 0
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
Logos.define IcalParserLogosToken do
  error_type Nil
  regex "[bB][eE][gG][iI][nN]", :R0, priority: 26
  regex "[eE][nN][dD]", :R1, priority: 25
  skip_regex "\\r?\\n[ \\t]", :R2, priority: 24
  regex "X-LRAMA-EXPR", :R3, priority: 23
  regex "[A-Za-z][A-Za-z0-9-]*", :R4, priority: 22
  regex "\\\"[^\\\"\\r\\n]*\\\"", :R5, priority: 21
  regex "\\\\[^\\r\\n]", :R6, priority: 20
  regex "[\\\\]", :R7, priority: 19
  regex "\\\"", :R8, priority: 18
  regex "[0-9]+", :R9, priority: 17
  regex "[^;,:=\\\"\\\\+\\-*\\/^%()<>\\r\\n]+", :R10, priority: 16
  regex "\\r?\\n", :R11, priority: 15
  token ":", :R12, priority: 14
  token ";", :R13, priority: 13
  token ",", :R14, priority: 12
  token "=", :R15, priority: 11
  token "+", :R16, priority: 10
  token "-", :R17, priority: 9
  token "*", :R18, priority: 8
  token "/", :R19, priority: 7
  token "%", :R20, priority: 6
  token "^", :R21, priority: 5
  token "(", :R22, priority: 4
  token ")", :R23, priority: 3
  token "<", :R24, priority: 2
  token ">", :R25, priority: 1
end
{% end %}

class IcalParserLexer
  include ::IcalParserSemanticTypes::Lexer

  getter context : IcalParseContext

  getter source_name : String


  def diagnostic_source : String
    @input
  end
{% if flag?(:use_logos_generated_lexer) %}
  @logos_lexer : Logos::Lexer(IcalParserLogosToken, String, Logos::NoExtras, Nil)? = nil
{% end %}

{% unless flag?(:use_logos_generated_lexer) %}
  YYLEX_TABLES = [
    [
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1,
    1, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 4, 1,
    1, 5, 1, 1, 6, 7, 8, 9, 10, 11, 1, 12,
    13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 14, 15,
    16, 17, 18, 1, 1, 19, 20, 19, 19, 21, 19, 19,
    19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19,
    19, 19, 19, 19, 22, 19, 19, 1, 23, 1, 24, 1,
    1, 19, 20, 19, 19, 21, 19, 19, 19, 19, 19, 19,
    19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19,
    19, 19, 19, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, -1, 1, -1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, -1, -1, -1, -1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    -1, 1, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 25, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 25, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 2, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, -1, 26, 26, -1, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 27, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, -1, 1, -1, 13, 13, 13, 13, 13, 13, 13, 13,
    13, 13, -1, -1, -1, -1, -1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    -1, 1, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, 28, 1, -1, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, -1, -1, -1, -1, -1, 1, 1, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    -1, 1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, -1, 1, 1, -1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, -1, 1, 1, -1, 1, 1,
    -1, -1, -1, -1, -1, 28, 1, -1, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, -1, -1, -1, -1, -1, 1,
    1, 29, 29, 29, 29, 30, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 1, -1, 1, -1, 1, 1, 29, 29, 29,
    29, 30, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 1,
    1, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 1,
    1, -1, 1, 1, -1, -1, -1, -1, -1, 28, 1, -1,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, -1, -1,
    -1, -1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 31, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, -1, 1, -1, 1,
    1, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 31, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, 32, 1, -1, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, -1, -1, -1, -1, -1, 1, 1, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    -1, 1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, -1, 33, 33, -1, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33, 33,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, -1, 26, 26, -1, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 27, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 28, -1, -1, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, -1, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, -1, 1, 1, -1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, -1, 1, 1, -1, 1, 1,
    -1, -1, -1, -1, -1, 28, 1, -1, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, -1, -1, -1, -1, -1, 1,
    1, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 1, -1, 1, -1, 1, 1, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 1,
    1, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 1,
    1, -1, 1, 1, -1, -1, -1, -1, -1, 28, 1, -1,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, -1, -1,
    -1, -1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 34,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, -1, 1, -1, 1,
    1, 29, 29, 29, 29, 29, 29, 34, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, 28, 1, -1, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, -1, -1, -1, -1, -1, 1, 1, 29, 29, 29,
    35, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    -1, 1, -1, 1, 1, 29, 29, 29, 35, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 28, -1, -1, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1, -1,
    -1, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    36, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, 28, 1, -1, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, -1, -1, -1, -1, -1, 1, 1, 29, 29, 29,
    29, 29, 29, 29, 29, 37, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    -1, 1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 29,
    29, 37, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, -1, 1, 1, -1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, -1, 1, 1, -1, 1, 1,
    -1, -1, -1, -1, -1, 28, 1, -1, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, -1, -1, -1, -1, -1, 1,
    1, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 1, -1, 1, -1, 1, 1, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, 28, -1, -1,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 38, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, -1, 1, 1, -1, 1, 1, -1, -1, -1, -1,
    -1, 28, 1, -1, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, -1, -1, -1, -1, -1, 1, 1, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 39, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 1,
    -1, 1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 39, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 28, -1, -1, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1, -1,
    -1, 40, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 1,
    1, -1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, -1, 1,
    1, -1, 1, 1, -1, -1, -1, -1, -1, 28, 1, -1,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, -1, -1,
    -1, -1, -1, 1, 1, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 1, -1, 1, -1, 1,
    1, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 28, -1, -1, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, -1, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 41, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 28, -1, -1, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1, -1,
    -1, 42, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, 43, -1, -1,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 28, -1, -1, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, -1, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 44, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 28, -1, -1, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1, -1,
    -1, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    45, 28, 28, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, 28, -1, -1,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 46, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 28, -1, -1, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, -1, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 47, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 28, -1, -1, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, -1, -1, -1, -1, -1, -1,
    -1, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, -1, -1, -1, -1, -1, -1, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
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
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ]
  YYLEX_ACCEPT_RULES = [
    [
    [] of Int32,
    [10],
    [11],
    [] of Int32,
    [8],
    [20],
    [22],
    [23],
    [18],
    [16],
    [14],
    [17],
    [19],
    [9, 10],
    [12],
    [13],
    [24],
    [15],
    [25],
    [4, 10],
    [4, 10],
    [4, 10],
    [4, 10],
    [7],
    [21],
    [2],
    [] of Int32,
    [5],
    [4],
    [4, 10],
    [4, 10],
    [4, 10],
    [4],
    [6],
    [4, 10],
    [1, 4, 10],
    [4],
    [4, 10],
    [4],
    [0, 4, 10],
    [4],
    [4],
    [4],
    [4],
    [4],
    [4],
    [4],
    [3, 4]
  ]
  ]

  YYLEX_PRECEDENCE_SIZE = 26
  YYLEX_IDENTITY_WIN = [
    0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0,
    1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0,
    0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, -1, -1, 0, -1,
    0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, -1, -1, 0, -1,
    -1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0
  ]
  YYLEX_LENGTH_MODE = [
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0
  ]
  SCANNER_ACCEPTS = [
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 15, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, 15, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 0, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
  ]
  ],
    [
    [
    -1, 10, -1, -1, -1, 20, 22, 23, 18, 16, -1, 17,
    19, 9, -1, -1, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, -1, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 14, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 14, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 14, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, 10, -1, -1, -1, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, -1, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, -1, -1, -1, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, -1, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, 22, -1, -1, -1, -1, 17,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, -1, -1, -1, 20, 22, 23, 18, 16, -1, 17,
    19, 9, -1, -1, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, 10, -1, -1, -1, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, -1, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, 24, -1, 25, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, 20, -1, 23, 18, 16, -1, 17,
    19, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    21, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 14, -1,
    -1, -1, 12, 13, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, 12, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ],
    [
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ],
    [
    [
    -1, -1, 11, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, 4, 4, 4, 4, -1,
    -1, 2, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ]
  ]
  FALLBACK_SCANNER_ACCEPTS = [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, 2, -1, 5, 4, 4, 4, 4, 4, 6, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ]
  ]
  FALLBACK_PROFILE_ACCEPTS = [
    [
    [
    -1, 10, 11, -1, 8, 20, 22, 23, 18, 16, 14, 17,
    19, 9, 12, 13, 24, 15, 25, 4, 4, 4, 4, 7,
    21, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, 5, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, 9, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, 4, 4, 4, 4, -1, 4, 1,
    4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 4, 3
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, 4, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, 4, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, 4, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, 10, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, 4, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, 4, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, 6, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ],
    [
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
    -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1
  ]
  ]
  ]
  FALLBACK_PROFILE_NEXT = [
    [
    [
    0, 1, 2, 0, 3, 5, 6, 7, 8, 9, 10, 11,
    12, 13, 15, 16, 17, 18, 19, 20, 20, 20, 20, 30,
    32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
  ],
    [
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
  ],
    [
    2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2,
    2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2,
    2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2,
    2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2
  ],
    [
    3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3,
    3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3,
    3, 3, 3, 4, 3, 3, 3, 3, 3, 3, 3, 3,
    3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3
  ],
    [
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4,
    4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
  ],
    [
    5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
    5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
    5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
    5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5
  ],
    [
    6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,
    6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,
    6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,
    6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6
  ],
    [
    7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7,
    7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7,
    7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7,
    7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7
  ],
    [
    8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8,
    8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8,
    8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8,
    8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8
  ],
    [
    9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9,
    9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9,
    9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9,
    9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9
  ],
    [
    10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10,
    10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10,
    10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10,
    10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10
  ],
    [
    11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11,
    11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11
  ],
    [
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12
  ],
    [
    13, 14, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13,
    13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13,
    13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13,
    13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13
  ],
    [
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14,
    14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14
  ],
    [
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15,
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15,
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15,
    15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15, 15
  ],
    [
    16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16,
    16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16,
    16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16,
    16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16
  ],
    [
    17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17,
    17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17,
    17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17,
    17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17
  ],
    [
    18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18,
    18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18,
    18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18,
    18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18
  ],
    [
    19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19,
    19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19,
    19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19,
    19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19, 19
  ],
    [
    20, 21, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20,
    20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20,
    20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 25,
    20, 20, 20, 22, 20, 20, 20, 20, 20, 20, 20, 28
  ],
    [
    21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21,
    21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21,
    21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21,
    21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21
  ],
    [
    22, 23, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22,
    22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22,
    22, 22, 22, 22, 24, 24, 22, 22, 22, 22, 22, 22,
    22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22
  ],
    [
    23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23,
    23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23,
    23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23,
    23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23, 23
  ],
    [
    24, 23, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24,
    24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24,
    24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24,
    24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24, 24
  ],
    [
    25, 26, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25,
    25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25,
    25, 25, 25, 25, 27, 27, 25, 25, 25, 25, 25, 25,
    25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25, 25
  ],
    [
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26,
    26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26, 26
  ],
    [
    27, 26, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27,
    27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27,
    27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27,
    27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27, 27
  ],
    [
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 29, 28, 28, 28, 28, 28, 28, 28,
    28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28
  ],
    [
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29,
    29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29
  ],
    [
    30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30,
    30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30,
    30, 30, 30, 30, 30, 30, 30, 30, 30, 31, 30, 30,
    30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30
  ],
    [
    31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31,
    31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31,
    31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31,
    31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31
  ],
    [
    32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32,
    32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32,
    32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32,
    32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32, 32
  ]
  ]
  ]

{% end %}
  YYLEX_STATE_COUNT = 1
  YYLEX_KIND = [1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
  YYLEX_LAYOUT = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  YYLEX_TOKEN = [IcalParser::YYSYMBOL_BEGIN, IcalParser::YYSYMBOL_END, -1, IcalParser::YYSYMBOL_EXPR_PROPERTY, IcalParser::YYSYMBOL_IDENT, IcalParser::YYSYMBOL_QSTRING, IcalParser::YYSYMBOL_ESCAPE, IcalParser::YYSYMBOL_BACKSLASH, IcalParser::YYSYMBOL_DQUOTE, IcalParser::YYSYMBOL_INTEGER, IcalParser::YYSYMBOL_TEXT, IcalParser::YYSYMBOL_NEWLINE, IcalParser::YYSYMBOL_COLON, IcalParser::YYSYMBOL_SEMICOLON, IcalParser::YYSYMBOL_COMMA, IcalParser::YYSYMBOL_EQUALS, IcalParser::YYSYMBOL_PLUS, IcalParser::YYSYMBOL_MINUS, IcalParser::YYSYMBOL_STAR, IcalParser::YYSYMBOL_SLASH, IcalParser::YYSYMBOL_PERCENT, IcalParser::YYSYMBOL_CARET, IcalParser::YYSYMBOL_LPAREN, IcalParser::YYSYMBOL_RPAREN, IcalParser::YYSYMBOL_LESS, IcalParser::YYSYMBOL_GREATER]
  YYLEX_VALUE_KIND = [3, 3, 0, 3, 3, 3, 3, 3, 3, 1, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
  YYLEX_KEYWORD = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]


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

  def initialize(@input : String, @context : IcalParseContext, @source_name : String)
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

  def next_token : ::IcalParserSemanticTypes::Token
    clear_layout
{% if flag?(:use_logos_generated_lexer) %}
    lexer = @logos_lexer ||= IcalParserLogosToken.lexer(@input)
    loop do
      token = lexer.next
      return eof_token if token.is_a?(Iterator::Stop)

      result = token.as(Logos::Result(IcalParserLogosToken, Nil))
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

  def next_token(profile : Lrama::Runtime::TokenProfile) : ::IcalParserSemanticTypes::Token
{% if flag?(:use_logos_generated_lexer) %}
    raise "Logos generated lexer does not support token profiles"
{% else %}
    scan_token(profile)
{% end %}
  end

{% unless flag?(:use_logos_generated_lexer) %}
  def next_token_for(profile : Lrama::Runtime::TokenProfile) : ::IcalParserSemanticTypes::Token
    next_token_with_fallback(profile)
  end


  private def scan_match(profile : Lrama::Runtime::TokenProfile?) : Tuple(Int32, Int32, Int32)
    return scan_match_fallback if profile.nil? && !FALLBACK_PROFILE_ACCEPTS.empty?
    start = @index
    dfa_state = 0
    best_rule = -1
    best_index = start
    table = YYLEX_TABLES[@state]
    row_map = YYLEX_ROW_MAP[@state]
    use_row_map = !row_map.empty?
    accept_rules = YYLEX_ACCEPT_RULES[@state]
    accept_row = scanner_accept_row(profile)

    while @index < @length
      byte = @bytes[@index]
      byte_value = byte.to_i
      row_index = use_row_map ? row_map[dfa_state] : dfa_state
      next_state = table[row_index * YYLEX_ROW_WIDTH + byte_value]
      break if next_state < 0
      dfa_state = next_state
      @index += 1
      candidate = scanner_candidate(accept_rules[dfa_state], profile, accept_row, dfa_state)
      if candidate >= 0 && (best_rule < 0 || length_prefers_new?(candidate, best_rule))
        best_rule = candidate
        best_index = @index
      end
    end
    {best_rule, best_index, start}
  end

  private def scan_match_fallback : Tuple(Int32, Int32, Int32)
    start = @index
    dfa_state = 0
    best_rule = -1
    best_index = start
    fallback_profile = 0
    table = YYLEX_TABLES[@state]
    row_map = YYLEX_ROW_MAP[@state]
    use_row_map = !row_map.empty?
    accept_rules = YYLEX_ACCEPT_RULES[@state]
    flat_fallback = FALLBACK_SCANNER_ACCEPTS[@state]?
    profile_accepts = FALLBACK_PROFILE_ACCEPTS[@state]?
    profile_nexts = FALLBACK_PROFILE_NEXT[@state]?

    while @index < @length
      byte = @bytes[@index]
      byte_value = byte.to_i
      row_index = use_row_map ? row_map[dfa_state] : dfa_state
      next_state = table[row_index * YYLEX_ROW_WIDTH + byte_value]
      break if next_state < 0
      dfa_state = next_state
      @index += 1
      next if accept_rules[dfa_state].empty?

      if profile_accepts && fallback_profile < profile_accepts.size
        accepts = profile_accepts[fallback_profile]
        rule = dfa_state < accepts.size ? accepts[dfa_state] : -1
        if rule >= 0
          best_rule = rule
          best_index = @index
        end
        if profile_nexts && fallback_profile < profile_nexts.size
          nexts = profile_nexts[fallback_profile]
          if dfa_state < nexts.size
            next_profile = nexts[dfa_state]
            fallback_profile = next_profile if next_profile >= 0
          end
        end
      end

      if flat_fallback && dfa_state < flat_fallback.size
        fallback_rule = flat_fallback[dfa_state]
        if fallback_rule >= 0 && YYLEX_KIND[fallback_rule] == 0
          if best_rule < 0 || length_prefers_new?(fallback_rule, best_rule)
            best_rule = fallback_rule
            best_index = @index
          end
        end
      end
    end
    {best_rule, best_index, start}
  end

  private def scanner_accept_row(profile : Lrama::Runtime::TokenProfile?) : Array(Int32)?
    if profile
      if state_id = profile.state_id
        if state_id >= 0 && state_id < SCANNER_ACCEPTS.size
          rows = SCANNER_ACCEPTS[state_id]
          return rows[@state] if @state >= 0 && @state < rows.size
        end
      end
      return nil
    end
    return FALLBACK_SCANNER_ACCEPTS[@state] if @state >= 0 && @state < FALLBACK_SCANNER_ACCEPTS.size
    nil
  end

  private def scanner_candidate(
    candidates : Array(Int32),
    profile : Lrama::Runtime::TokenProfile?,
    row : Array(Int32)?,
    dfa_state : Int32,
  ) : Int32
    if row && dfa_state < row.size
      rule = row[dfa_state]
      return rule if rule >= 0
    end
    select_rule_at_state(candidates, profile)
  end

  private def select_rule_at_state(candidates : Array(Int32), profile : Lrama::Runtime::TokenProfile?) : Int32
    best = -1
    candidates.each do |candidate|
      next unless profile.nil? || YYLEX_KIND[candidate] == 0 || profile.includes?(YYLEX_TOKEN[candidate])
      if best < 0
        best = candidate
      else
        value = YYLEX_IDENTITY_WIN[candidate * YYLEX_PRECEDENCE_SIZE + best]
        best = candidate if value == 1 || (value == 0 && candidate < best)
      end
    end
    best
  end

  private def length_prefers_new?(candidate : Int32, best : Int32) : Bool
    value = YYLEX_LENGTH_MODE[candidate * YYLEX_PRECEDENCE_SIZE + best]
    case value
    when 2 then true
    when -2 then false
    when 1 then false
    else true
    end
  end


  private def scan_token(profile : Lrama::Runtime::TokenProfile?) : ::IcalParserSemanticTypes::Token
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

  private def next_token_with_fallback(profile : Lrama::Runtime::TokenProfile) : ::IcalParserSemanticTypes::Token
    saved_index = @index

    saved_location_index = @location_index
    saved_line = @line
    saved_column = @column

    clear_layout
    while @index < @length
      last_accept, last_index, start = scan_match(profile)
      if last_accept < 0

        # Layout already selected by this parser state is committed. Fallback
        # starts at the first unmatched byte after it, with its text retained.
        @index = start


        while @index < @length
          last_accept, last_index, fallback_start = scan_match(nil)
          if last_accept < 0
            @index = fallback_start + 1

            location = token_location(fallback_start, 1)

            return ::IcalParserSemanticTypes::Token.new(IcalParser::YYUNDEF, location: location, byte_start: fallback_start, byte_end: fallback_start + 1)
          end
          @index = last_index
          if YYLEX_KIND[last_accept] == 0
            append_layout(fallback_start, last_index - fallback_start) if YYLEX_LAYOUT[last_accept] == 1
            next
          end
          return build_token(last_accept, fallback_start, last_index - fallback_start)
        end
        return eof_token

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
  private def logos_rule_index(token : IcalParserLogosToken) : Int32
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
    when .r13?
      13
    when .r14?
      14
    when .r15?
      15
    when .r16?
      16
    when .r17?
      17
    when .r18?
      18
    when .r19?
      19
    when .r20?
      20
    when .r21?
      21
    when .r22?
      22
    when .r23?
      23
    when .r24?
      24
    when .r25?
      25
    else
      -1
    end
  end
{% end %}

  private def eof_token

    ::IcalParserSemanticTypes::Token.new(IcalParser::YYEOF, location: token_location(@length, 0), byte_start: @length, byte_end: @length)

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



    value_kind = YYLEX_VALUE_KIND[rule_index]
    if value_kind == 0
      return ::IcalParserSemanticTypes::Token.new(token_id, location: location, byte_start: start, byte_end: start + length)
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
    ::IcalParserSemanticTypes::Token.new(token_id, value, location, byte_start: start, byte_end: start + length)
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

class IcalParser
  def self.run(io : IO = STDIN)
    input = io.gets_to_end
    parser = new
    parser.parse(IcalParserLexer.new(input))
    parser
  end
end




class IcalParser
  protected def on_error(token : IcalParserSemanticTypes::Token, expected_tokens : Array(String)?) : Nil
    token_label = token_name(token.sym)
    context.add_error("syntax error", token.location, token_label, expected_tokens)
    super(token, expected_tokens)
  end

  def debug_token_name(symbol : Int32) : String
    token_name(symbol)
  end
end

if PROGRAM_NAME.ends_with?("ical_parser")
  input = STDIN.gets_to_end
  context = IcalParseContext.new
  options = IcalParseOptions.new(strict: ENV["ICAL_STRICT"]? == "1")
  parser = IcalParser.new(context, options)
  lexer = IcalParserLexer.new(input, context, "<stdin>")

  if ENV["ICAL_TOKENS"]? == "1"
    loop do
      token = lexer.next_token
      break if token.sym == IcalParser::YYEOF
      value = token.value
      location = token.location
      pos = location ? "#{location.first_line}:#{location.first_column}" : "?"
      puts "#{parser.debug_token_name(token.sym)} #{value.inspect} @#{pos}"
    end
    exit 0
  end

  status = parser.parse(lexer)
  if document = context.document
    puts "ICALendars: #{document.calendars.size} components=#{document.find_components("VEVENT").size} events"
    dump = uninitialized Proc(IcalComponent, Int32, Nil)
    dump = ->(component : IcalComponent, depth : Int32) do
      pad = "  " * depth
      puts "#{pad}#{component.name}"
      component.properties.each do |property|
        puts "#{pad}  #{property.to_s}"
      end
      component.components.each { |child| dump.call(child, depth + 1) }
    end
    document.components.each { |component| dump.call(component, 0) }
  end

  if ENV["ICAL_STATS"]? == "1"
    puts "stats source=#{lexer.source_name} shifts=#{context.shifts} reductions=#{context.reductions} reduce_length=#{context.reduce_length} pops=#{context.popped_states} error_shifts=#{context.error_token_shifts} initial_actions=#{context.initial_actions} recovered=#{context.recovered_errors} diagnostics=#{context.errors.size} codespan=#{parser.diagnostics.size}"
  end

  unless context.errors.empty?
    context.errors.each { |error| STDERR.puts error.format }
  end
  if status != 0 || !context.errors.empty?
    exit 1
  end
end
