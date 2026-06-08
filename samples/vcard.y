/*
 * vCard parser sample for lrama Crystal output.
 *
 * Usage:
 *   crystal run src/lrama/main.cr -- samples/vcard.y -o samples/vcard_parser.cr
 *   crystal build samples/vcard_parser.cr -o temp/vcard_parser
 *   cat samples/vcard_input.vcf | temp/vcard_parser
 */

%{
require "../src/lrama/runtime"
%}

%token TEXT NEWLINE

%locations

%lexer {
  token NEWLINE /\r?\n/
  token TEXT /[^\r\n]+/ string
}

%%

card: lines
    ;

lines: /* empty */
     | lines line
     ;

line: TEXT NEWLINE
      {
        process_line(as_s($1))
      }
    | NEWLINE
    ;

%%

class VcardParser
  getter version : String?
  getter full_name : String?
  getter properties : Hash(String, Array(String))

  def initialize
    super
    @properties = Hash(String, Array(String)).new { |h, k| h[k] = [] of String }
    @in_vcard = false
    @closed = false
  end

  def as_s(value : Lrama::Runtime::Value) : String
    case value
    when String
      value
    when Slice(UInt8)
      String.new(value)
    when Nil
      ""
    else
      value.to_s
    end
  end

  def process_line(raw : String)
    line = raw.strip
    return if line.empty?

    if line == "BEGIN:VCARD"
      @in_vcard = true
      return
    end

    if line == "END:VCARD"
      @closed = true
      return
    end

    key, value = line.split(":", 2)
    return unless value

    key_up = key.upcase
    case key_up
    when "VERSION"
      @version = value
    when "FN"
      @full_name = value
    else
      @properties[key_up] << value
    end
  end

  def valid?
    @in_vcard && @closed && !version.nil? && !full_name.nil?
  end

  def dump
    puts "vCard parsed successfully"
    puts "VERSION: #{version || "(missing)"}"
    puts "FN: #{full_name || "(missing)"}"
    properties.each do |name, values|
      values.each { |value| puts "#{name}: #{value}" }
    end
  end

  def self.token_name(symbol : Int32) : String
    case symbol
    when YYEOF
      "YYEOF"
    when YYSYMBOL_TEXT
      "TEXT"
    when YYSYMBOL_NEWLINE
      "NEWLINE"
    else
      "TOKEN_#{symbol}"
    end
  end
end

if PROGRAM_NAME.ends_with?("vcard_parser")
  input = STDIN.gets_to_end
  if ENV["VCARD_TOKENS"]?
    lexer = VcardParserLexer.new(input)
    loop do
      token = lexer.next_token
      name = VcardParser.token_name(token.sym)
      break if name == "YYEOF"
      value = token.value
      if value
        puts "#{name} #{value}"
      else
        puts name
      end
    end
  else
    parser = VcardParser.new
    lexer = VcardParserLexer.new(input)
    result = parser.parse(lexer)
    if result == 0 && parser.valid?
      parser.dump
    else
      STDERR.puts "parse error"
      exit 1
    end
  end
end
